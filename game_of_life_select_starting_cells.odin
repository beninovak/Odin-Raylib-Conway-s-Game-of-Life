package main

import "core:fmt"
import "core:strings"
import "core:os"
import "core:slice"

import rl "vendor:raylib"

import "shared:ui"

is_running : bool = false
step_counter: int = 1
start_button, stop_button, restart_button, load_button, save_button : ^ui.Button

start_game :: proc() {
    is_running = true
    start_button.draw = false
    stop_button.draw = true
    load_button.draw = false
    save_button.draw = false
}

stop_game :: proc() {
    is_running = false
    stop_button.draw = false
    start_button.draw = true
}

grid_cells_ref: ^[]bool;
restart_game :: proc() {
    is_running = false
    step_counter = 0
    start_button.draw = true
    stop_button.draw = false
    restart_button.draw = false
    load_button.draw = true
    save_button.draw = true

    for y in 0..< row_count {
        for x in 0..< column_count {
            grid_cells_ref^[y * column_count + x] = false
        }
    }
}


/* Save file format definition

File extension: .gols (game of life save)

HEADER: Always 6 bytes:

- First four bytes:   GOLS
- Second byte:        width
- Third byte:         height

DATA:
The data is split into groups of three bytes.
The first two are the size(n), the third is the value (cell state).
The size defines the value(third byte) of the next n cells.

VALIDATION:
1. If the total number of cells defined by the three byte data groups exceeds width x height (as defined in the header), the file is invalid.
2. Since the third byte represents the cell state (alive or dead), the only allowed values for it are 0 and 1.

Save file format definition end */


load_file_selection_command := os.Process_Desc {
    // Spodn command odpre file picker dialog v Linuxu (GNOME) Js mam GNOME, boli me kurac za KDE trenutno. Don't care za Windows.
   command = {
       "zenity", "--file-selection",  "--title=\"Select save file to load\""
   }
}
load_game :: proc() {
    state, stdout, stderr, err := os.process_exec(load_file_selection_command, context.allocator)
    defer delete(stdout)
    defer delete(stderr)

    if err != nil || state.exit_code != 0 || !state.success {
        // TODO: Add error message text rectangle
        // TODO - ui Error popup
        return
    }

    file_name := strings.trim_right(string(stdout), "\n\r")
    file_data, read_err := os.read_entire_file(file_name, context.allocator)
    if read_err != nil {
        // TODO: Add error message text rectangle
        // TODO - ui Error popup
        return
    }

    if !slice.has_prefix(file_data, []u8 { u8('G'), u8('O'), u8('L'), u8('S') }) {
        // TODO: Add error message text rectangle -> invalid header
        // TODO - ui Error popup
        ui.create_popup("Invalid file header. Should be \"GOLS\".", .Error, .None, true)
        return
    }

    file_width := u8(file_data[4])
    file_height := u8(file_data[5])

    row_count = int(file_height)
    column_count = int(file_width)

    total_length: u16 = 0
    max_length: u32 = u32(row_count * column_count)
    // Start reading data at the 7th byte. First 6 is the header.
    for i := 6; i < len(file_data); i += 3 {
        high_byte := u8(file_data[i])
        low_byte := u8(file_data[i+1])
        cell_state := file_data[i+2] == u8(0x01)

        num_of_state: u16 = u16(high_byte) << 8 + u16(low_byte)
        if u32(total_length + num_of_state) > max_length {
            // TODO: ui Error -> File specifies too many cells
            return
        }

        for index in total_length ..< total_length + num_of_state {
            grid_cells_ref^[index] = cell_state
        }

        total_length += num_of_state
    }

    ui.create_popup(strings.concatenate({"Loaded save file with name: ", file_name}), .Success, .Ok, true)
}

save_file_command := os.Process_Desc {
   command = {
       "zenity", "--file-selection",  "--directory"
   }
}
save_game :: proc() {
    // Spodn command odpre file picker dialog (samo izbira folderja). Kle se bo shranu save file.
    state, stdout, stderr, err := os.process_exec(save_file_command, context.allocator)
    defer delete(stdout)
    defer delete(stderr)

    if err != nil || state.exit_code != 0 || !state.success {
        // TODO: Add error message text rectangle
        return
    }

    folder_to_save_to := strings.trim_right(string(stdout), "\r\n")
    if !os.is_directory(folder_to_save_to) {
        // TODO - ui Error popup with .OK, .CANCEL., .TRY_AGAIN? options
        return
    }

    data: [dynamic]u8 = make([dynamic]u8, 0, 6 + row_count * column_count) // 6 is the header size
    defer delete(data)
    append(&data, u8('G'), u8('O'), u8('L'), u8('S'), u8(row_count), u8(column_count))

    count_of_last_state: u16 = 0 // u16 cuz 2 bytes for length (check save file format definition)
    low_byte, high_byte: u8
    last_state := grid_cells_ref^[0]
    for cell in grid_cells_ref^ {
        if last_state == cell {
            count_of_last_state += 1
            continue
        }

        low_byte = u8(count_of_last_state & 0xFF)
        high_byte = u8(count_of_last_state >> 8)
        append(&data, high_byte, low_byte, u8(last_state))
        last_state = cell
        count_of_last_state = 1
    }
    low_byte = u8(count_of_last_state & 0xFF)
    high_byte = u8(count_of_last_state >> 8)
    append(&data, high_byte, low_byte, u8(last_state))

    save_path, concat_err := strings.concatenate({folder_to_save_to, "/save.gols"}, context.allocator)
    if concat_err != nil {
        // TODO: ui Error popup with .CANCEL...ker pač kva druzga pa boš če concat shitta the bed...hja
    }

    if save_err := os.write_entire_file(save_path, data[:]); save_err != nil {
        // TODO: ui Error popup with .OK, .RETRY
        return
    }
    // TODO: ui Success message with path and file name printed
}

game_of_life_select_starting_cells :: proc(grid_texture: rl.RenderTexture2D, max_steps: int, step_time: f32) {
    // ALSINA_FONT: rl.Font = rl.LoadFont("Alsina.ttf");

    grid_cells: []bool = make([]bool, row_count * column_count)
    grid_cells_ref = &grid_cells
    defer grid_cells_ref = nil
    defer delete(grid_cells)

    min_x, min_y: int = 0, 0
    max_x: int = column_count
    max_y: int = row_count

    time_since_last_step: f32 = 0
    game_over_text: cstring = "It's so Joever!"

    cells_to_flip: [dynamic][2]int = make([dynamic][2]int, 32)
    defer delete(cells_to_flip)

    game_over_text_size := rl.MeasureText(game_over_text, 48)

    start_button = ui.create_button_with_text(
        background_color = rl.PURPLE,
        text_color = rl.WHITE,
        text = "START",
        font_size = 32,
        draw = true,
        has_border = true,
        alignment = .BOTTOM_RIGHT,
        callback = start_game
    )
    stop_button = ui.create_button_with_text(
        background_color = rl.YELLOW,
        text_color = rl.BLACK,
        text = "STOP",
        font_size = 32,
        draw = false,
        has_border = true,
        alignment = .BOTTOM_RIGHT,
        callback = stop_game
    )
    restart_button = ui.create_button_with_text(
        background_color = rl.RED,
        text_color = rl.WHITE,
        text = "RESTART",
        font_size = 32,
        draw = false,
        has_border = true,
        alignment = .BOTTOM_RIGHT,
        callback = restart_game,
    )
    load_button = ui.create_button_with_text(
        background_color = rl.PINK,
        text_color = rl.WHITE,
        text = "LOAD",
        font_size = 32,
        draw = true,
        has_border = true,
        alignment = .TOP_CENTRE,
        callback = load_game,
    )
    save_button = ui.create_button_with_text(
        background_color = rl.GREEN,
        text_color = rl.WHITE,
        text = "SAVE",
        font_size = 32,
        draw = true,
        has_border = true,
        alignment = .TOP_RIGHT,
        callback = save_game, // TODO - First open a popup asking for save file name -> Then on name confirm actually call save_game
    )

    defer ui.delete_buttons()

    for !rl.WindowShouldClose() {
        rl.BeginDrawing()
        rl.DrawTexture(grid_texture.texture, 0, 0, step_counter >= max_steps ? rl.DARKGRAY : rl.WHITE)

        for y in min_y ..< max_y {
            for x in min_x ..< max_x {
                if grid_cells[y * row_count + x] {
                    // rl.DrawRectangle(i32(x * cell_size_x), i32(y * cell_size_y + 1), i32(cell_size_x - 1), i32(cell_size_y - 1), rl.YELLOW)
                    rl.DrawRectangleV(rl.Vector2{f32(x) * cell_size_x, f32(y) * cell_size_y + 1}, rl.Vector2{cell_size_x - 1, cell_size_y - 1}, rl.YELLOW)
                } else {
                    // rl.DrawRectangle(i32(x * cell_size_x), i32(y * cell_size_y + 1), i32(cell_size_x - 1), i32(cell_size_y - 1), rl.LIGHTGRAY)
                    rl.DrawRectangleV(rl.Vector2{f32(x) * cell_size_x, f32(y) * cell_size_y + 1}, rl.Vector2{cell_size_x - 1, cell_size_y - 1}, rl.LIGHTGRAY)
                }
            }
        }

        // Game over
        if (step_counter >= max_steps) {
            rl.DrawTexture(grid_texture.texture, 0, 0, rl.DARKGRAY)
            ui.draw_text_background(window_width / 2, window_height / 2, rl.PURPLE, rl.WHITE, game_over_text, 48, true, true)
            restart_button.draw = true
            start_button.draw = false
            stop_button.draw = false
            is_running = false
        }

        ui.draw_popup() // TODO: Premisl o vrstem redu draw_popup pa draw_buttons. Kva če maš button, in čez narisan popup z buttoni?
        ui.draw_buttons()
        ui.draw_text_background(16, 16, rl.PURPLE, rl.WHITE, fmt.caprintf("Step: %d / %d", step_counter, max_steps), 20, true, false)
        rl.DrawFPS(window_width - 100, 20)
        rl.EndDrawing()

        ui.check_popup_outside_click()
        ui.check_button_actions()

        if !is_running && rl.IsMouseButtonReleased(.LEFT) {
            mouseX := f32(rl.GetMouseX())
            mouseY := f32(rl.GetMouseY())

            cell_x: int = int(mouseX / cell_size_x)
            cell_y: int = int(mouseY / cell_size_y)
            grid_cells[cell_y * column_count + cell_x] = !grid_cells[cell_y * column_count + cell_x]
        }

        if !is_running {
            continue
        }

        if (step_counter < max_steps) {
            time_since_last_step += rl.GetFrameTime()

            if time_since_last_step < step_time {
                continue
            }

            for y in min_y ..< max_y {
                for x in min_x ..< max_x {
                    neighbours_count: int = get_neighbour_count(x, y, grid_cells)
                    if grid_cells[y * column_count + x] {
                        if y < min_y {
                            min_y = y
                        }
                        if y > max_y {
                            max_y = y
                        }
                        if x < min_x {
                            min_x = x
                        }
                        if x > max_x {
                            max_x = x
                        }

                        if neighbours_count < 2 || neighbours_count > 3 {
                            append_to_array_if_room_else_resize(&cells_to_flip, [2]int {y, x})
                        }
                    } else if neighbours_count == 3 {
                        append_to_array_if_room_else_resize(&cells_to_flip, [2]int {y, x})
                    }
                }
            }

            for cell in cells_to_flip {
                grid_cells[cell[0] * column_count + cell[1]] = !grid_cells[cell[0] * column_count + cell[1]]
            }
            clear(&cells_to_flip)

            time_since_last_step = 0

            step_counter += 1
        }
    }
}

append_to_array_if_room_else_resize :: proc(array: ^[dynamic][2]int, element: [2]int) {
    if (len(array) >= cap(array)) {
        resize(array, cap(array) * 2)
    }
    append(array, element)
}

get_neighbour_count:: proc(x, y : int, grid_cells: []bool) -> int {
    x := x
    y := y

    if x - 1 < 0 || y - 1 < 0 || x + 1 >= column_count || y + 1 >= row_count {
        return 0
    }

    count: int = 0
    if grid_cells[(y - 1) * column_count + x - 1] {
        count += 1
    }
    if grid_cells[(y - 1) * column_count + x] {
        count += 1
    }
    if grid_cells[(y - 1) * column_count + x + 1] {
        count += 1
    }
    if grid_cells[y * column_count + x - 1] {
        count += 1
    }
    if grid_cells[y * column_count + x + 1] {
        count += 1
    }
    if grid_cells[(y + 1) * column_count + x - 1] {
        count += 1
    }
    if grid_cells[(y + 1) * column_count + x] {
        count += 1
    }
    if grid_cells[(y + 1) * column_count + x + 1] {
        count += 1
    }
    return count
}
