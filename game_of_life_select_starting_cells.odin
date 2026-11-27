package main

import "core:fmt"
import rl "vendor:raylib"
import h "helpers"
import "ui"

is_running : bool = false;
step_counter: int = 0;
grid_cells: [h.ROW_COUNT][h.COLUMN_COUNT]bool;

start_game :: proc() {
    is_running = true;
    start_button.do_draw = false;
    stop_button.do_draw = true;
}

stop_game :: proc() {
    is_running = false;
    stop_button.do_draw = false;
    start_button.do_draw = true;
}

restart_game :: proc() {
    is_running = false;
    step_counter = 0;
    start_button.do_draw = true;
    stop_button.do_draw = false;
    restart_button.do_draw = false;

    for y in 0..<h.ROW_COUNT {
        for x in 0..< h.COLUMN_COUNT {
            grid_cells[y][x] = false;
        }
    }
}

start_button, stop_button, restart_button : ^ui.Button;

game_of_life_select_starting_cells :: proc(grid_texture: rl.RenderTexture2D) {

    // ALSINA_FONT: rl.Font = rl.LoadFont("Alsina.ttf");

    min_x, min_y: int = 0, 0;
    max_x: int = h.COLUMN_COUNT;
    max_y: int = h.ROW_COUNT;
    MAX_STEPS :: 75;

    STEP_TIME_SECONDS : f32: 0.05;
    time_since_last_step: f32 = 0;

    cells_to_flip: [dynamic][2]int = make([dynamic][2]int, 32);
    defer delete(cells_to_flip);

    game_over_text_size := rl.MeasureText(h.GAME_OVER_TEXT, 48);

    start_button = ui.create_button_with_text(
        rl.PURPLE,
        rl.WHITE,
        "START",
        32,
        true,
        .BOTTOM_RIGHT,
        start_game
    );
    stop_button = ui.create_button_with_text(
        rl.YELLOW,
        rl.BLACK,
        "STOP",
        32,
        false,
        .BOTTOM_RIGHT,
        stop_game
    );
    restart_button = ui.create_button_with_text(
        rl.RED,
        rl.WHITE,
        "RESTART",
        32,
        false,
        .BOTTOM_RIGHT,
        restart_game,
    )
    defer ui.delete_buttons();

    for !rl.WindowShouldClose() {
        rl.BeginDrawing();
        rl.DrawTexture(grid_texture.texture, 0, 0, step_counter >= MAX_STEPS ? rl.DARKGRAY : rl.WHITE);
        rl.DrawFPS(1180, 20);

        for y in min_y..< max_y {
            for x in min_x..< max_x {
                if grid_cells[y][x] {
                    rl.DrawRectangle(i32(x * h.CELL_SIZE), i32(y * h.CELL_SIZE) + 1, h.CELL_SIZE - 1, h.CELL_SIZE - 1, rl.YELLOW);
                } else {
                    rl.DrawRectangle(i32(x * h.CELL_SIZE), i32(y * h.CELL_SIZE) + 1, h.CELL_SIZE - 1, h.CELL_SIZE - 1, rl.LIGHTGRAY);
                }
            }
        }

        // Game over
        if (step_counter >= MAX_STEPS) {
            rl.DrawRectangle((h.WINDOW_WIDTH / 2) - 250, (h.WINDOW_HEIGHT / 2) - 50, 500, 100, rl.PURPLE);
            rl.DrawText(h.GAME_OVER_TEXT, (h.WINDOW_WIDTH / 2) - (game_over_text_size / 2), (h.WINDOW_HEIGHT / 2) - 24, 48, rl.WHITE);
            restart_button.do_draw = true;
            start_button.do_draw = false;
            stop_button.do_draw = false;
        }

        ui.draw_buttons();
        rl.DrawRectangle(10, 10, 100, 32, rl.PURPLE);
        rl.DrawText(fmt.caprintf("Step: %d ", step_counter + 1), 22, 18, 20, rl.WHITE);
        rl.EndDrawing();

        ui.check_for_button_clicks();

        if !is_running && rl.IsMouseButtonReleased(.LEFT) {
            mouseX := rl.GetMouseX();
            mouseY := rl.GetMouseY();

            cellX : i32 = mouseX / h.CELL_SIZE;
            cellY : i32 = mouseY / h.CELL_SIZE;
            fmt.println(mouseX, mouseY, cellX, cellY);
            grid_cells[cellY][cellX] = !grid_cells[cellY][cellX];
        }

        if !is_running {
            continue;
        }

        if (step_counter < MAX_STEPS) {
            time_since_last_step += rl.GetFrameTime();

            if time_since_last_step < STEP_TIME_SECONDS {
                continue;
            }

            for y in min_y ..< max_y {
                for x in min_x ..< max_x {
                    neighbours_count: int = h.get_neighbour_count(x, y, grid_cells);
                    if grid_cells[y][x] {
                        if y < min_y {
                            min_y = y;
                        }
                        if y > max_y {
                            max_y = y;
                        }
                        if x < min_x {
                            min_x = x;
                        }
                        if x > max_x {
                            max_x = x;
                        }

                        if neighbours_count < 2 || neighbours_count > 3 {
                            h.append_to_array_if_room_else_resize(&cells_to_flip, [2]int {y, x})
                        }
                    } else if neighbours_count == 3 {
                        h.append_to_array_if_room_else_resize(&cells_to_flip, [2]int {y, x})
                    }
                }
            }

            for cell in cells_to_flip {
                grid_cells[cell[0]][cell[1]] = !grid_cells[cell[0]][cell[1]];
            }
            clear(&cells_to_flip);

            time_since_last_step = 0;

            step_counter += 1;
        }
    }
}
