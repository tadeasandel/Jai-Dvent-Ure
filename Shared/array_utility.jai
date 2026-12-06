Array_Modification :: enum
{
    unchanged;
    rotate_90;
    rotate_180;
    rotate_270;
    flip_vertically;
    flip_horizontally;
    reflect_top_left_to_bottom_right;
    reflect_top_right_to_bottom_left;
}

modify_array :: (array : *$Grid, modification : Array_Modification)
{
    rows := array.*;
    T :: type_of(rows[0][0]);

    size := rows.count;
    if size == 0
    {
        return;
    }

    last := size - 1;

    for row : rows
    {
        assert(row.count == size);
    }

    result := NewArray(size * size, T);
    defer array_free(result);

    for y : 0..last
    {
        for x : 0..last
        {
            new_x := x;
            new_y := y;

            if modification ==
            {
                case .unchanged;
                {
                    // Keep the original coordinates.
                }
                case .rotate_90;
                {
                    new_x = last - y;
                    new_y = x;
                }
                case .rotate_180;
                {
                    new_x = last - x;
                    new_y = last - y;
                }
                case .rotate_270;
                {
                    new_x = y;
                    new_y = last - x;
                }
                case .flip_vertically;
                {
                    new_y = last - y;
                }
                case .flip_horizontally;
                {
                    new_x = last - x;
                }
                case .reflect_top_left_to_bottom_right;
                {
                    new_x = y;
                    new_y = x;
                }
                case .reflect_top_right_to_bottom_left;
                {
                    new_x = last - y;
                    new_y = last - x;
                }
            }

            result_index := new_y * size + new_x;
            result[result_index] = rows[y][x];
        }
    }

    for y : 0..last
    {
        for x : 0..last
        {
            result_index := y * size + x;
            rows[y][x] = result[result_index];
        }
    }
}

array_copy_2d :: (grid : $Grid) -> [][] type_of(grid[0][0])
{
    T :: type_of(grid[0][0]);
    copied := NewArray(grid.count, [] T);

    for y : 0..grid.count - 1
    {
        copied[y] = array_copy(grid[y]);
    }

    return copied;
}

array_free_2d :: (grid : $Grid)
{
    for i : 0..grid.count - 1
    {
        array_free(grid[i]);
    }

    array_free(grid);
}