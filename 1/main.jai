#import "Basic"()(MEMORY_DEBUGGER=true);
#import "File";
#import "String";
#import "Hash_Table";
#import "Math";
#load "../Shared/symbol_counter.jai";

Number_Counter :: struct
{
    value : int;
    count := 0;
}

main :: () 
{
    defer report_memory_leaks();

    contents, ok := read_entire_file("advent_data.txt");
    defer free(contents);
    if !ok
    {
        print("expected to see advent data file");
        return;
    }

    lines := split(contents, "\n");
    defer array_free(lines);

    counter: Table(string, int);
    defer table_reset(*counter);

    get_repeated_symbols_counted(*lines, *counter);

    print("table has % entries \n", counter.count);
    first : Number_Counter;
    second : Number_Counter;
    third : Number_Counter;

    first_smallest : Number_Counter;
    first_smallest.count = S64_MAX;

    second_smallest : Number_Counter;
    second_smallest.count = S64_MAX;
    
    third_smallest : Number_Counter;
    third_smallest.count = S64_MAX;

    for times, value : counter
    {
        number := string_to_int(value);
        print("number % is present % times\n", number, times);
        if times > first.count
        {
            third = second;
            second = first;
            first.count = times;
            first.value = number;
        }
        else if times > second.count
        {
            third = second;
            second.count = times;
            second.value = number;
        }
        else if times > third.count
        {
            third.count = times;
            third.value = number;
        }

        if times < first_smallest.count
        {
            third_smallest = second_smallest;
            second_smallest = first_smallest;
            first_smallest.count = times;
            first_smallest.value = number;
        }
        else if times < second_smallest.count
        {
            third_smallest = second_smallest;
            second_smallest.count = times;
            second_smallest.value = number;
        }
        else if times < third_smallest.count
        {
            third_smallest.count = times;
            third_smallest.value = number;
        }
    }

    result := first.value * second.value * third.value;
    print("highest repeated values are %, %, % and their multiplication is %\n", first, second, third, result);
    result_smallest := first_smallest.value * second_smallest.value * third_smallest.value;
    print("smallest repeated values are %, %, % and their multiplication is %\n", first_smallest, second_smallest, third_smallest, result_smallest);
}