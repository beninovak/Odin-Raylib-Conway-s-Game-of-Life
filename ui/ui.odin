package ui

import rl "vendor:raylib"
import "core:strings"

BUTTON_VERTICAL_PADDING :: 8;
BUTTON_HORIZONTAL_PADDING :: 12;
ADJACENT_BUTTON_GAP :: 24;
SCREEN_ALIGNMENT_PADDING :: 32;

Text_Alignment :: enum {
    LEFT, CENTRE, RIGHT
}

Screen_Alignment :: enum {
    TOP_LEFT, TOP_CENTRE, TOP_RIGHT,
    MIDDLE_LEFT, MIDDLE_CENTRE, MIDDLE_RIGHT,
    BOTTOM_LEFT, BOTTOM_CENTRE, BOTTOM_RIGHT,
}

Button :: struct {
    bounds: rl.Rectangle,
    background_color: rl.Color,
    text: string,
    text_color: rl.Color,
    font_size: int,
    do_draw: bool,
    alignment: Screen_Alignment,
    on_click: proc(),
    // TODO: Add hover color
    // TODO: Add text alignment
};

@(private)
buttons : [dynamic]Button;

create_button_with_text :: proc (
    background_color, text_color: rl.Color,
    text: string, font_size: int,
    is_visible: bool,
    alignment: Screen_Alignment,
    callback: proc()
) -> Button {
    text_width: int = int(rl.MeasureText(strings.clone_to_cstring(text, context.temp_allocator), i32(font_size)));

    window_width := rl.GetScreenWidth();
    window_height := rl.GetScreenHeight();

    new_button := Button {
        bounds = rl.Rectangle {
            f32(window_width) - SCREEN_ALIGNMENT_PADDING - f32(text_width) - 2*BUTTON_HORIZONTAL_PADDING,
            f32(window_height) - SCREEN_ALIGNMENT_PADDING - f32(font_size) - 2*BUTTON_VERTICAL_PADDING,
            f32(text_width) + 2*BUTTON_HORIZONTAL_PADDING,
            f32(font_size) + 2*BUTTON_VERTICAL_PADDING },
        background_color = background_color,
        text = text,
        text_color = text_color,
        font_size = font_size,
        do_draw = is_visible,
        on_click = callback,
    };

    append(&buttons, new_button);
    return new_button;
}

check_for_button_clicks :: proc () {
    mouse_position := rl.GetMousePosition();
    // TODO: Only check for buttons with do_draw to prevent clicking on hidden buttons
    for btn in buttons {
        if btn.do_draw && rl.IsMouseButtonReleased(.LEFT) && rl.CheckCollisionPointRec(mouse_position, btn.bounds) {
            btn.on_click();
        }
    }
}

draw_buttons :: proc() {
    for btn in buttons {
        if !btn.do_draw {
            continue;
        }
        // TODO: If multiple buttons have the same placement, align button n to the edge of button n-1 + ADJACENT_BUTTON_GAP
        // Default padding: l12, t8, r12, b8
        rl.DrawRectangleRec(btn.bounds, btn.background_color);
        rl.DrawText(
            strings.clone_to_cstring(btn.text),
            i32(btn.bounds.x) + BUTTON_HORIZONTAL_PADDING,
            i32(btn.bounds.y) + BUTTON_VERTICAL_PADDING,
            i32(btn.font_size),
            btn.text_color
        );
    }
}

toggle_button_visibility :: proc(button: Button) {
    for &btn in buttons {
        if btn == button {
            btn.do_draw = !btn.do_draw;
        }
    }
}

delete_buttons :: proc() {
    delete(buttons);
}
