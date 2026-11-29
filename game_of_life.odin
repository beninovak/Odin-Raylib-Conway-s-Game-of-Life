package main

import "core:fmt"
import rl "vendor:raylib"
import h "helpers"

game_of_life :: proc() {
    // starting_cells := [?][2]int { {15, 13}, {15, 14}, {15, 15}, {16, 13} }; // Stable horizontal ellipse
    // starting_cells := [?][2]int { {15, 13}, {16, 13}, {17, 13}, {18, 13} }; // Stable vertical ellipse
    // starting_cells := [?][2]int { {15, 13}, {16, 14}, {16, 15}, {16, 16} }; // Death
    starting_cells := [?][2]int { {15, 15}, {16, 16}, {17, 14}, {17, 15}, {17, 16} }; // Glider

    grid_cells: [h.ROW_COUNT][h.COLUMN_COUNT]bool;

    // ALSINA_FONT: rl.Font = rl.LoadFont("Alsina.ttf");

    rl.InitWindow(h.WINDOW_WIDTH, h.WINDOW_HEIGHT, "Game of life - preset starting cells")
    rl.SetTargetFPS(120);

    grid_texture := rl.LoadRenderTexture(h.WINDOW_WIDTH, h.WINDOW_HEIGHT);
    defer rl.UnloadRenderTexture(grid_texture);

    rl.BeginTextureMode(grid_texture);
    rl.ClearBackground(rl.LIGHTGRAY);

    for i in 0..<h.ROW_COUNT {
        rl.DrawLineV(rl.Vector2{0, f32((i+1) * h.CELL_SIZE)}, rl.Vector2{h.WINDOW_WIDTH, f32((i+1) * h.CELL_SIZE)}, rl.DARKPURPLE);
    }
    for i in 0..<h.COLUMN_COUNT {
        rl.DrawLineV(rl.Vector2{f32((i+1) * h.CELL_SIZE), 0}, rl.Vector2{f32((i+1) * h.CELL_SIZE), h.WINDOW_HEIGHT,}, rl.DARKPURPLE);
    }
    rl.EndTextureMode();

    for cell, index in starting_cells {
        fmt.assertf(cell[0] > 0, "Cell %d out of bounds! y < 0", index);
        fmt.assertf(cell[0] < h.ROW_COUNT, "Cell %d out of bounds! y > h.ROW_COUNT", index);
        fmt.assertf(cell[1] > 0, "Cell %d out of bounds! x < 0", index);
        fmt.assertf(cell[1] < h.COLUMN_COUNT, "Cell %d out of bounds! x > h.COLUMN_COUNT", index);
        grid_cells[cell[0]][cell[1]] = true;
    }

    min_x, min_y: int = 0, 0;
    max_x: int = h.COLUMN_COUNT;
    max_y: int = h.ROW_COUNT;
    max_steps :: 75;

    step_counter: int = 0;

    STEP_TIME_SECONDS : f32: 0.05;
    time_since_last_step: f32 = 0;

    cells_to_flip: [dynamic][2]int = make([dynamic][2]int, 32);
    defer delete(cells_to_flip);

    game_over_text_size := rl.MeasureText(h.GAME_OVER_TEXT, 48);

    for !rl.WindowShouldClose() {
        rl.BeginDrawing();

        rl.DrawTexture(grid_texture.texture, 0, 0, step_counter >= max_steps ? rl.DARKGRAY : rl.WHITE);
        // TODO: Optimize so that only grid cells from -1 to +1 x and y of the last known max can be checked.

        rl.DrawFPS(1180, 20);
        rl.DrawRectangle(10, 10, 100, 32, rl.PURPLE);
        rl.DrawText(fmt.caprintf("Step: %d ", step_counter + 1), 22, 18, 20, rl.WHITE);

        if (step_counter >= max_steps) {
            rl.DrawRectangle((h.WINDOW_WIDTH / 2) - 250, (h.WINDOW_HEIGHT / 2) - 50, 500, 100, rl.PURPLE);
            rl.DrawText(h.GAME_OVER_TEXT, (h.WINDOW_WIDTH / 2) - (game_over_text_size / 2), (h.WINDOW_HEIGHT / 2) - 24, 48, rl.WHITE);
        }

        for y in min_y..< max_y {
            for x in min_x..< max_x {
                if grid_cells[y][x] {
                    rl.DrawRectangle(i32(x * h.CELL_SIZE), i32(y * h.CELL_SIZE) + 1, h.CELL_SIZE - 1, h.CELL_SIZE - 1, rl.YELLOW);
                }
            }
        }
        // TODO: Draw step counter
        rl.EndDrawing();

        if (step_counter < max_steps) {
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
