#import "Basic"()(MEMORY_DEBUGGER=true);
#import "String";
#import "File";
#import "Pool";
#import "Hash_Table";
#import "Math";
#load "../Shared/symbol_counter.jai";
#load "../Shared/math_utility.jai";

Heap :: #import "Default_Allocator";

get_waypoint_distance :: (waypoints: *[..] string, waypoint_map: *Table(string, int), waypoint_program: *[..] string) -> int
{
    distance_traveled := 0;
    current := 0;
    for waypoint : waypoint_program.*
    {
        next := table_find_pointer(waypoint_map, waypoint);
        if !next
        {
            log_error("failed to find waypoint % this should never happen", waypoint);
            exit(1);
        }

        print("found waypoint %\n", waypoint);

        distance: int;
        if current >= next.*
        {
            distance = difference(current, waypoints.count) + next.*;
        }
        else
        {
            distance = difference(current, next.*);
        }

        print("going from % to % takes % distance\n", current, next.*, distance);
        distance_traveled += distance;
        current = next.*;
    }

    return distance_traveled;
}

main :: ()
{
    defer report_memory_leaks();

    pool : Pool;
    set_allocators(*pool, Heap.allocator);
    defer release(*pool);

    allocator : Allocator = {pool_allocator_proc, *pool};

    waypoints: [..] string;
    waypoints.allocator = allocator;

    waypoint_map: Table(string, int);
    waypoint_map.allocator = allocator;

    waypoint_program: [..] string;
    waypoint_program.allocator = allocator;

    waypoint_program_repetitions: Table(string, int);
    waypoint_program_repetitions.allocator = allocator;

    waypoint_program_longest: [..] string;
    waypoint_program_longest.allocator = allocator;

    pattern_file_content, ok := read_entire_file("WaypointPattern.txt");
    defer free(pattern_file_content);
    if !ok
    {
        print("failed to load pattern file\n");
        return;
    }

    for i: 0..pattern_file_content.count - 1
    {
        array_add(*waypoints, slice(pattern_file_content, i, 1));
    }

    for i: 0..waypoints.count - 1
    {
        waypoint_name := waypoints[i];
        print("adding to waypoint map % with index %\n", waypoint_name, i);
        table_add(*waypoint_map, waypoints[i], i);
    }

    waypoint_program_file_content, ok2 := read_entire_file("WaypointProgram.txt");
    defer free(waypoint_program_file_content);
    if !ok2
    {
        print("failed to load waypont program\n");
        return;
    }

    for i: 0..waypoint_program_file_content.count - 1
    {
        array_add(*waypoint_program, slice(waypoint_program_file_content, i, 1));
    }

    get_repeated_symbols_counted(*waypoint_program, *waypoint_program_repetitions);
    longest_pattern := string.[
        "r",
        "v",
        "b",
        "g",
        "y",
        "o",
    ];

    for symbol : longest_pattern
    {
        rep_count := table_find_pointer(*waypoint_program_repetitions, symbol);
        if !rep_count continue;
        for i: 1..rep_count.*
        {
            array_add(*waypoint_program_longest, symbol);
        }
    }


    original_distance := get_waypoint_distance(*waypoints, *waypoint_map, *waypoint_program);
    longest_distance := get_waypoint_distance(*waypoints, *waypoint_map, *waypoint_program_longest);

    print("there are % waypoints and program has % steps\n", waypoints.count, waypoint_program.count);
    print("distance traveled in total %, longest distance %\n", original_distance, longest_distance);
}