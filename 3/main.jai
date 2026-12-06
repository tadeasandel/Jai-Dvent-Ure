#import "Basic"()(MEMORY_DEBUGGER=true);
#import "String";
#import "File";
#load "../Shared/array_utility.jai";

array_is_valid_index_2D :: (array: *[..][..] $t, x : int, y : int) -> bool
{
    if x >= 0 && array.count > 0 && x <= array.count - 1
    {
        return array_is_valid_index(*((array.*)[x]), y);
    }

    return false;
}

array_is_valid_index :: (array: *[..] $t, index : int) -> bool
{
    return index >= 0 && array.count > 0 && index <= array.count - 1;
}

main :: ()
{
    defer report_memory_leaks();

    full_map, ok := read_entire_file("map.txt");
    defer free(full_map);
    if !ok
    {
        log_error("no map found");
        exit(1);
    }

    grid_map : [..] [..] bool;
    defer array_free_2d(grid_map);

    lines := split(full_map, "\n");
    defer array_free(lines);
    for i: 0..lines.count - 1
    {
        line := lines[i];
        row: [..] bool;
        for y: 0..line.count - 1
        {
            cell := slice(line, y, 1);
            is_marker := cell == "#";
            array_add(*row, is_marker);
        }

        array_add(*grid_map, row);
    }

    print("grid has % elements", grid_map.count);

    squares_found := 0;
    for upper_row : 0..grid_map.count - 1
    {
        row := grid_map[upper_row];
        for left_col : 0..row.count - 1
        {
            is_rectangle_top_left_corner := row[left_col];
            if is_rectangle_top_left_corner
            {
                for right_col : left_col + 1..row.count - 1
                {
                    is_rectangle_top_right_corner := row[right_col];
                    if is_rectangle_top_right_corner
                    {
                        square_size := right_col - left_col;
                        lower_row := upper_row + square_size;
                        if array_is_valid_index_2D(*grid_map, lower_row, left_col) && grid_map[lower_row][left_col]
                        {
                            if array_is_valid_index_2D(*grid_map, lower_row, right_col) && grid_map[lower_row][right_col]
                            {
                                squares_found += 1;
                                print("found square on coords [%,%][%,%]\n", upper_row, left_col, upper_row, right_col);
                                print("                       [%,%][%,%]\n", lower_row, left_col, lower_row, right_col);
                            }
                        }
                    }
                }
            }
        }
    }

    rotatable_squares_found := 0;
    for upper_row : 0..grid_map.count - 2
    {
        row := grid_map[upper_row];
        for left_col : 0..row.count - 2
        {
            is_rectangle_top_left_corner := row[left_col];
            if is_rectangle_top_left_corner
            {
                for second_upper_row : upper_row..grid_map.count - 2
                {
                    second_row := grid_map[second_upper_row];
                    for right_col : left_col + 1..row.count - 1
                    {
                        if !array_is_valid_index(*second_row, right_col)
                        {
                            print("we will fail runtime with data % % % %", upper_row, left_col, second_upper_row, right_col);
                        }
                        is_rectangle_top_right_corner := second_row[right_col];
                        if is_rectangle_top_right_corner
                        {
                            // square_size := right_col - left_col;
                            row_diff := second_upper_row - upper_row;
                            col_diff := right_col - left_col;

                            if array_is_valid_index_2D(*grid_map, upper_row + col_diff, left_col - row_diff) && grid_map[upper_row + col_diff][left_col - row_diff]
                            {
                                if array_is_valid_index_2D(*grid_map, second_upper_row + col_diff, right_col - row_diff) && grid_map[second_upper_row + col_diff][right_col - row_diff]
                                {
                                    print("found rotatable square on coords [%,%][%,%]\n", upper_row, left_col, second_upper_row, right_col);
                                    print("                                 [%,%][%,%]\n", upper_row + col_diff, left_col - row_diff, second_upper_row + col_diff, right_col - row_diff);
                                    if row_diff > 0
                                    {
                                        print("it was diagonal\n");
                                    }
                                    rotatable_squares_found += 1;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    print("Squares found in total % , if we include rotational %", squares_found, rotatable_squares_found);
}