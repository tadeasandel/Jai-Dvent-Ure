#import "Basic"()(MEMORY_DEBUGGER=true);
#import "String";
#import "File";
#import "Hash_Table";
#load "../Shared/array_utility.jai";

Coordinate :: struct
{
    x : int;
    y : int;
}

Light :: struct
{
    light_id : int;
    connected_to_ids : Table(int, bool);
}

main :: ()
{
    defer report_memory_leaks();
    defer reset_temporary_storage();

    lights_content, ok := read_entire_file("light_wiring.txt");
    defer free(lights_content);
    if !ok
    {
        log_error("failed to read light wiring file");
        exit(1);
    }

    light_map : Table(int, Light);
    defer table_reset(*light_map);
    light_bindings := split(lights_content, "\n");
    defer array_free(light_bindings);
    
    mark := get_temporary_storage_mark();
    defer set_temporary_storage_mark(mark);
    push_allocator(temp);

    for light_binding : light_bindings
    {
        separated := split(light_binding, "-");
        light_id_string := separated[0];
        light_id := string_to_int(light_id_string);

        connected_to_ids := split(separated[1], ",");

        light := table_find_pointer(*light_map, light_id);
        if light
        {
            // Good, do nothing
        }
        else
        {
            new_light : Light;
            light = table_add(*light_map, light_id, new_light);
            light.light_id = light_id;
        }

        for connected_to_id_string : connected_to_ids
        {
            // Filling our light connections
            connected_to_id := string_to_int(connected_to_id_string);
            my_connection := table_find_pointer(*light.connected_to_ids, connected_to_id);
            if my_connection
            {
                // Good, do nothing
            }
            else
            {
                table_add(*light.connected_to_ids, connected_to_id, false);
            }

            // Filling the other light connections
            other_light := table_find_pointer(*light_map, connected_to_id);
            if other_light
            {
                entry := table_find_pointer(*other_light.connected_to_ids, light_id);
                if entry
                {
                    // Good, do nothing
                }
                else
                {
                    table_add(*other_light.connected_to_ids, light_id, false);
                }
            }
            else
            {
                new_other_light : Light;
                other_light = table_add(*light_map, connected_to_id, new_other_light);
                other_light.light_id = connected_to_id;
                print("establishing connection of ID % with ID %\n", connected_to_id, light_id);
                table_add(*other_light.connected_to_ids, light_id, false);
            }
        }
    }

    highest := 0;
    winner_light_id := 0;
    for light, light_id : light_map
    {
        connected_ids_string : string;
        for temp, connected_to_id : light.connected_to_ids
        {
            connected_ids_string = tprint("% [%]", connected_ids_string, connected_to_id);
        }

        if light.connected_to_ids.count > highest
        {
            highest = light.connected_to_ids.count;
            winner_light_id = light_id;
        }

        print("light of id % (%) has % connections %\n", tprint("%", light_id), tprint("%", light.light_id), light.connected_to_ids.count, connected_ids_string);
    }

    print("winner id is % with % connections\n", winner_light_id, highest);

    lights_grid : [..][..] Light;
    defer array_free_2d(lights_grid);
    first_corner : Light;
    for light, light_id : light_map
    {
        if light.connected_to_ids.count == 2
        {
            print("found first corner %\n", light.light_id);
            first_corner = light;
            break;
        }
    }

    searching_second_corner := true;
    second_corner : Light;
    next_wall := first_corner;
    seen : [..] int;
    defer array_free(seen);
    array_add(*seen, next_wall.light_id);

    first_row : [..] Light;
    defer array_free(first_row);
    array_add(*first_row, first_corner);

    row_counter := 0;

    // construct first row
    while searching_second_corner
    {
        for discard, id : next_wall.connected_to_ids
        {
            if array_find(seen, id)
            {
                continue;
            }

            array_add(*seen, id);

            light := table_find_pointer(*light_map, id);
            if light.connected_to_ids.count ==
            {
                case 2;
                {
                    second_corner = light.*;
                    searching_second_corner = false;
                    print("2 found second corner %\n", light.light_id);
                    array_add(*first_row, light.*);
                    break;
                }
                case 3;
                {
                    print("3 we found a wall good %\n", light.light_id);
                    next_wall = light.*;
                    array_add(*first_row, light.*);
                    break;
                }
                case 4;
                {
                    print("4 inside grid, not our current target %\n", light.light_id);
                    continue;
                }
            }
        }
    }

    array_add(*lights_grid, first_row);

    // verify first row
    for i : 0..first_row.count - 1
    {
        light := first_row[i];
        if light.connected_to_ids.count == 2
        {
            assert(i == 0 || i == first_row.count - 1);
            continue;
        }

        prev := first_row[i - 1];
        prev_found := table_contains(*light.connected_to_ids, prev.light_id);
        assert(prev_found);

        next := first_row[i + 1];
        next_found := table_contains(*light.connected_to_ids, next.light_id);
        assert(next_found);
    }

    // construct second row, we either do the rest in the next loop OR we add a condition that specifically index 1 does not search 2 heights while the other ones do
    for current_row : 1..first_row.count - 1
    {
        row : [..] Light;
        // Assume square
        for current_col : 0..first_row.count - 2
        {
            light_above_me := lights_grid[current_row - 1][current_col];
            // We need to cover last element actually, maybe loop one element less since last col is always known
            light_above_next := lights_grid[current_row - 1][current_col + 1];
            light_above_prev : Light;
            is_first_col := current_col == 0;
            if !is_first_col
            {
                light_above_prev = lights_grid[current_row - 1][current_col - 1];
            }
            
            light_above_my_above : Light;
            is_second_row := current_row == 1;
            if !is_second_row
            {
                light_above_my_above = lights_grid[current_row - 2][current_col];
            }

            for dicard, connected_id : light_above_me.connected_to_ids
            {
                if connected_id == light_above_next.light_id
                {
                    // wrong direction
                    continue;
                }

                // again gotta check ending probably or something
                if !is_first_col && connected_id == light_above_prev.light_id
                {
                    continue;
                }

                if !is_second_row && connected_id == light_above_my_above.light_id
                {
                    continue;
                }

                me := table_find_pointer(*light_map, connected_id);
                assert(me != null);
                array_add(*row, me);

                // construct the last column in advance
                if current_col == first_row.count - 2
                {
                    light_above_my_above_next : Light;
                    if !is_second_row
                    {
                        light_above_my_above_next = lights_grid[current_row - 2][current_col + 1];
                    }

                    for also_dicard, wall_connected_id : light_above_next.connected_to_ids
                    {
                        if wall_connected_id == light_above_me.light_id
                        {
                            continue;
                        }

                        if !is_second_row && wall_connected_id == light_above_my_above_next.light_id
                        {
                            continue;
                        }

                        next := table_find_pointer(*light_map, wall_connected_id);
                        assert(next != null);
                        array_add(*row, next);
                        break;
                    }
                }
                break;
            }
        }

        print("constructed row %\n", current_row);
        array_add(*lights_grid, row);
    }

    light_coordinate_map : Table(int, Coordinate);
    defer table_reset(*light_coordinate_map);

    for x: 0..lights_grid.count - 1
    {
        light_row := lights_grid[x];
        row_string := tprint("row %", x);
        for y: 0..light_row.count - 1
        {
            light := light_row[y];
            table_add(*light_coordinate_map, light.light_id, {x, y});
            row_string = tprint("% col % -> id [%],", row_string, y, light.light_id);
        }
        print(tprint("%\n", row_string));
    }

    middle_row_index := lights_grid.count / 2;
    middle_row := lights_grid[middle_row_index];
    middle_column_index := middle_row.count / 2;
    middle_light := lights_grid[middle_row_index] [middle_column_index];
    print("middle light is col %, row % of id %\n", middle_column_index, middle_row_index, middle_light.light_id);

    main_light_ids := int.[1, 2, 3];
    target_light_coordinates := Coordinate.[
        {47, 30},
        {29, 59},
        {56, 35},
    ];
    // light with id 1 is col 36 row 13
    // target             col 47 row 30
    // light with id 2 is col 7  row 31
    // target             col 29 row 59
    // light with id 3 is col 31 row 4
    // target             col 56 row 35

    possible_modifications := Array_Modification.[
        Array_Modification.unchanged,
        Array_Modification.rotate_90,
        Array_Modification.rotate_180,
        Array_Modification.rotate_270,
        Array_Modification.flip_vertically,
        Array_Modification.flip_horizontally,
        Array_Modification.reflect_top_left_to_bottom_right,
        Array_Modification.reflect_top_right_to_bottom_left,
    ];

    for modification : possible_modifications
    {
        copied_lights_grid := array_copy_2d(lights_grid);
        modify_array(*copied_lights_grid, modification);

        copied_light_coordinate_map : Table(int, Coordinate);
        defer table_reset(*copied_light_coordinate_map);

        for x: 0..copied_lights_grid.count - 1
        {
            light_row := copied_lights_grid[x];
            for y: 0..light_row.count - 1
            {
                light := light_row[y];
                table_add(*copied_light_coordinate_map, light.light_id, {y, x});
            }
        }

        deltas : [main_light_ids.count] Coordinate;
        current_light_coordinates : [main_light_ids.count] Coordinate;
        for i : 0..main_light_ids.count - 1 
        {
            light_id := main_light_ids[i];
            light_coordinates := table_find_pointer(*copied_light_coordinate_map, light_id);
            if !light_coordinates
            {
                exit(1);
            }

            current_light_coordinates[i] = light_coordinates.*;
            current_light_coordinate := current_light_coordinates[i];

            delta := *deltas[i];
            delta.x = target_light_coordinates[i].x - current_light_coordinate.x;
            delta.y = target_light_coordinates[i].y - current_light_coordinate.y;
        }

        are_deltas_alignted := true;
        target_delta := deltas[0];
        for i : 1..deltas.count - 1
        {
            delta := deltas[i];
            if delta.x != target_delta.x || delta.y != target_delta.y
            {
                are_deltas_alignted = false;
                break;
            }
        }

        if !are_deltas_alignted
        {
            continue;
        }

        for i : 1..deltas.count - 1
        {
            delta := deltas[i];
            assert(target_light_coordinates[i].x == current_light_coordinates[i].x + delta.x, "x is % instead of %", current_light_coordinates[i].x + delta.x, target_light_coordinates[i].x);
            assert(target_light_coordinates[i].y == current_light_coordinates[i].y + delta.y, "y is % instead of %", current_light_coordinates[i].y + delta.y, target_light_coordinates[i].y);
        }

        queried_light_id := 2026;
        light_coordinates := table_find_pointer(*copied_light_coordinate_map, queried_light_id);
        if !light_coordinates
        {
            exit(1);
        }

        light_coordinates.x += target_delta.x;
        light_coordinates.y += target_delta.y;
        print("our queried light id % will after application of modification % and offset [%,%] have new coordinates [%,%]", queried_light_id, modification, target_delta.x, target_delta.y, light_coordinates.x, light_coordinates.y);
        break;
    }
}