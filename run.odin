package main

import "core:os"
import "core:strings"
import "core:strconv"

import rl "vendor:raylib"

window_width :: 960
window_height :: 960

cell_size: int = 40
grid_size: int = 32

row_count: int = window_width / cell_size
column_count: int = window_height / cell_size


main::proc() {
    max_steps : int = 100
    step_time : f32 = 0.5

    // max_steps: int = os.args();
    for arg in os.args {
        parts: []string = strings.split(arg, "=")
        if (len(parts) < 2) {
            continue
        }

        switch parts[0] {
            case "max_steps":
                max_steps = strconv.parse_int(parts[1]) or_continue
                break

            case "step_time":
                step_time = strconv.parse_f32(parts[1]) or_continue
                break

            case "grid_size": // TODO - TBD kuko bi to naredu. Če določš grid_size, more bit CELL_SIZE dinamičn. Razmisl...

            case "run_file": // TODO - Maybe direkt zalaufa save state?
                // Maybe kle direkt sam populatam grid_cells_ref?
                load_game()
        }
    }

    rl.InitWindow(window_width, window_height, "Game of life - selectable starting cells")
    rl.SetTargetFPS(120)

    grid_texture := rl.LoadRenderTexture(window_width, window_height)
    defer rl.UnloadRenderTexture(grid_texture)

    rl.BeginTextureMode(grid_texture)
    rl.ClearBackground(rl.LIGHTGRAY)

    for i in 0..< row_count {
        rl.DrawLineV(rl.Vector2{0, f32((i+1) * cell_size)}, rl.Vector2{window_width, f32((i+1) * cell_size)}, rl.DARKPURPLE)
    }
    for i in 0..< column_count {
        rl.DrawLineV(rl.Vector2{f32((i+1) * cell_size), 0}, rl.Vector2{f32((i+1) * cell_size), window_height}, rl.DARKPURPLE)
    }
    rl.EndTextureMode()

    game_of_life_select_starting_cells(grid_texture, max_steps, step_time)
}
