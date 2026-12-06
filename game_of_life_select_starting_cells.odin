package main

import "core:fmt"
import "core:strings"
import "core:os"

import rl "vendor:raylib"

import "shared:ui"

is_running : bool = false
step_counter: int = 1
// grid_cells: [row_count][column_count]bool // TODO: Uporab make(), ker bo grid size customizable, torej ne bom mogu met fixed array-ov.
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

grid_cells_ref: ^[][]bool;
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
            grid_cells_ref^[y][x] = false
        }
    }
}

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
        return
    }

    file_name := strings.trim_right(string(stdout), "\n\r")
    if file_data, err:= os.read_entire_file(file_name, context.allocator); err != nil {
        // TODO: Add error message text rectangle
        return
    }

    // Parse file
}

save_file_command := os.Process_Desc {
   command = {
       "zenity", "--file-selection",  "--directory"
   }
}
save_game :: proc() {
    // Spodn command odpre file picker dialog (samo izbira folderja). Kle se bo shranu save file.
}

game_of_life_select_starting_cells :: proc(grid_texture: rl.RenderTexture2D, max_steps: int, step_time: f32) {
    // ALSINA_FONT: rl.Font = rl.LoadFont("Alsina.ttf");

    grid_cells: [][]bool = make([][]bool, row_count)
    grid_cells_ref = &grid_cells

    for i in 0 ..< row_count {
        grid_cells[i] = make([]bool, column_count)
    }
    defer {
        defer grid_cells_ref = nil
        for i in 0 ..< row_count {
            delete(grid_cells[i])
        }
        delete(grid_cells)
    }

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
        callback = save_game,
    )

    defer ui.delete_buttons()

    for !rl.WindowShouldClose() {
        rl.BeginDrawing()
        rl.DrawTexture(grid_texture.texture, 0, 0, step_counter >= max_steps ? rl.DARKGRAY : rl.WHITE)

        for y in min_y..< max_y {
            for x in min_x..< max_x {
                if grid_cells[y][x] {
                    rl.DrawRectangle(i32(x * cell_size), i32(y * cell_size + 1), i32(cell_size - 1), i32(cell_size - 1), rl.YELLOW)
                } else {
                    rl.DrawRectangle(i32(x * cell_size), i32(y * cell_size + 1), i32(cell_size - 1), i32(cell_size - 1), rl.LIGHTGRAY)
                }
            }
        }

        // Game over
        if (step_counter >= max_steps) {
            rl.DrawTexture(grid_texture.texture, 0, 0, rl.DARKGRAY)
            ui.draw_text_background(window_width / 2, window_height / 2, rl.PURPLE, rl.WHITE, string(game_over_text), 48, true, true)
            restart_button.draw = true
            start_button.draw = false
            stop_button.draw = false
            is_running = false
        }

        ui.draw_buttons()
        ui.draw_text_background(16, 16, rl.PURPLE, rl.WHITE, fmt.aprintf("Step: %d / %d", step_counter, max_steps), 20, true, false)
        rl.DrawFPS(1180, 20)
        rl.EndDrawing()

        ui.check_for_button_clicks()

        if !is_running && rl.IsMouseButtonReleased(.LEFT) {
            mouseX := int(rl.GetMouseX())
            mouseY := int(rl.GetMouseY())

            cellX: int = mouseX / cell_size
            cellY: int = mouseY / cell_size
            grid_cells[cellY][cellX] = !grid_cells[cellY][cellX]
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
                    if grid_cells[y][x] {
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
                grid_cells[cell[0]][cell[1]] = !grid_cells[cell[0]][cell[1]]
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

get_neighbour_count:: proc(x, y : int, grid_cells: [][]bool) -> int {
    x := x
    y := y

    if x - 1 < 0 || y - 1 < 0 || x + 1 >= column_count || y + 1 >= row_count {
        return 0
    }

    count: int = 0
    if grid_cells[y - 1][x - 1] {
        count += 1
    }
    if grid_cells[y - 1][x] {
        count += 1
    }
    if grid_cells[y - 1][x + 1] {
        count += 1
    }
    if grid_cells[y][x - 1] {
        count += 1
    }
    if grid_cells[y][x + 1] {
        count += 1
    }
    if grid_cells[y + 1][x - 1] {
        count += 1
    }
    if grid_cells[y + 1][x] {
        count += 1
    }
    if grid_cells[y + 1][x + 1] {
        count += 1
    }
    return count
}
