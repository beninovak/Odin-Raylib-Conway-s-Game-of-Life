package helpers

append_to_array_if_room_else_resize :: proc(array: ^[dynamic][2]int, element: [2]int) {
    if (len(array) >= cap(array)) {
        resize(array, cap(array) * 2);
    }
    append(array, element);
}

get_neighbour_count:: proc(x, y : int, grid_cells: [ROW_COUNT][COLUMN_COUNT]bool) -> int {
    x := x;
    y := y;

    if x - 1 < 0 || y - 1 < 0 || x + 1 >= COLUMN_COUNT || y + 1 >= ROW_COUNT {
        return 0;
    }

    count: int = 0;
    if grid_cells[y - 1][x - 1] {
        count += 1;
    }
    if grid_cells[y - 1][x] {
        count += 1;
    }
    if grid_cells[y - 1][x + 1] {
        count += 1;
    }
    if grid_cells[y][x - 1] {
        count += 1;
    }
    if grid_cells[y][x + 1] {
        count += 1;
    }
    if grid_cells[y + 1][x - 1] {
        count += 1;
    }
    if grid_cells[y + 1][x] {
        count += 1;
    }
    if grid_cells[y + 1][x + 1] {
        count += 1;
    }
    return count;
}
