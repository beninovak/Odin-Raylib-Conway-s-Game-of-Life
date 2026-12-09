package main

import "core:os"
import "core:slice"
import "core:fmt"
import "core:strings"
import "core:strconv"

import rl "vendor:raylib"

window_width, window_height: i32
cell_size_x, cell_size_y: f32 = 40.0, 40.0 // TODO: 40 is default...check
row_count, column_count: int = 40, 40;

main::proc() {
    // Giga retarded alert: Če daš width in height na 0, 0 bo Raylib uporabu native resolution...to ni nikjer documented
    // Rešitev najdu kle: https://www.reddit.com/r/raylib/comments/k4v7n0/getting_windows_desktop_width_and_height/
    rl.SetConfigFlags({.WINDOW_UNDECORATED})
    // rl.InitWindow(0, 0, "Game of life - selectable starting cells")
    rl.InitWindow(1280, 1280, "Game of life - selectable starting cells")
    defer rl.CloseWindow()
    // rl.MaximizeWindow()
    rl.SetTargetFPS(120)

    window_width = rl.GetScreenWidth()
    window_height = rl.GetScreenHeight()
    max_steps : int = 100
    step_time : f32 = 0.5

    legal_commands: []string = {"max_steps", "step_time", "grid_width", "grid_height"}
    for arg in os.args {
        parts: []string = strings.split(arg, "=")
        if (len(parts) < 2) {
            continue
        }

        if !slice.contains(legal_commands, parts[0]) {
            fmt.println("=====================================================================================")
            fmt.println("Invalid argument: ", parts[0])
            fmt.println("=====================================================================================")
            return
        }

        switch parts[0] {
            case "max_steps":
                max_steps = strconv.parse_int(parts[1]) or_continue
                break

            case "step_time":
                step_time = strconv.parse_f32(parts[1]) or_continue
                break

            case "grid_width":
                column_count_cmd := strconv.parse_int(parts[1]) or_continue
                if column_count_cmd > 256 {
                    // TODO - print error -> Warn about max 256 size
                    return
                }
                cell_size_x = f32(window_width) / f32(column_count_cmd)

            case "grid_height":
                row_count_cmd := strconv.parse_int(parts[1]) or_continue
                if row_count_cmd > 256 {
                    // TODO - print error -> Warn about max 256 size
                    return
                }
                cell_size_y = f32(window_height) / f32(row_count_cmd)

            //case "run_file": // TODO - Maybe direkt zalaufa save state?
                // Maybe kle direkt sam populatam grid_cells_ref?
                // load_game()
        }
    }

    grid_texture := rl.LoadRenderTexture(window_width, window_height)
    defer rl.UnloadRenderTexture(grid_texture)

    rl.BeginTextureMode(grid_texture)
    rl.ClearBackground(rl.LIGHTGRAY)

    for i in 0..< row_count {
        rl.DrawLineV(rl.Vector2{0, f32((i)+1) * cell_size_y}, rl.Vector2{f32(window_width), f32((i)+1) * cell_size_y}, rl.DARKPURPLE)
    }
    for i in 0..< column_count {
        rl.DrawLineV(rl.Vector2{f32((i)+1) * cell_size_x, 0}, rl.Vector2{f32((i)+1) * cell_size_x, f32(window_height)}, rl.DARKPURPLE)
    }

    // rl.DrawLineEx(rl.Vector2{f32(column_count) * cell_size_x, 0}, rl.Vector2{f32(column_count) * cell_size_x, f32(window_height)}, 3, rl.RED)
    // rl.DrawLineEx(rl.Vector2{0, f32(row_count) * cell_size_y}, rl.Vector2{f32(window_width), f32(row_count) * cell_size_y}, 3, rl.RED)
    rl.EndTextureMode()

    game_of_life_select_starting_cells(grid_texture, max_steps, step_time)
}
