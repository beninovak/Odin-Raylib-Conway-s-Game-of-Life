package main

import "core:os"
import "core:strings"
import "core:strconv"

import rl "vendor:raylib"

import h "helpers"

main::proc() {

    max_steps : int = 100;
    step_time : f32 = 0.5;

    aaa := os.args;

    // max_steps: int = os.args();
    for a in os.args {
        parts: []string = strings.split(a, "=");
        if (len(parts) < 2) {
            continue;
        }

        switch parts[0] {
            case "max_steps":
                max_steps = strconv.parse_int(parts[1]) or_continue;
                break;

            case "step_time":
                step_time = strconv.parse_f32(parts[1]) or_continue;
                break;
        }
    }

    rl.InitWindow(h.WINDOW_WIDTH, h.WINDOW_HEIGHT, "Game of life - selectable starting cells")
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

    // game_of_life();
    game_of_life_select_starting_cells(grid_texture, max_steps, step_time);
}
