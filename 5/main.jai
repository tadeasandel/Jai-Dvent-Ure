#import "Basic"()(MEMORY_DEBUGGER=true);
#import "String";
#import "File";
#import "Hash_Table";

get_button_instruction_string :: (button: Button) -> string
{
    if button.type == 
    {
        case .nothing;
        {
            return "[nothing]";
        }
        case .multiply;
        {
            return tprint("[*%]", button.number);
        }
        case .divide;
        {
            return tprint("[/%]", button.number);
        }
        case .number;
        {
            return tprint("[%]", button.number);
        }
        case .replace;
        {
            return tprint("[%->%]", button.number, button.second_number);
        }
        case .backspace;
        {
            return tprint("[bksp]");
        }
        case .oct;
        {
            return tprint("[oct]");
        }
    }

    log_error("unknown instruction type");
    exit(1);
    return "";
}

apply_button :: (button: Button, to_number: *int)
{
    mark := get_temporary_storage_mark();
    defer set_temporary_storage_mark(mark);
    push_allocator(temp);

    if button.type == 
    {
        case .unknown;
        {
            print("unknown type of button");
            exit(1);
        }
        case .nothing;
        {
            // do nothing! :D
        }
        case .multiply;
        {
            print("before multiplication % by %\n", to_number.*, button.number);
            to_number.* = to_number.* * button.number;
            print("after multiplication %\n", to_number.*);
        }
        case .divide;
        {
            if to_number.* == 0 || button.number == 0
            {
                // avoid diving zero or division by zero
                return;
            }

            print("before divide % by %\n", to_number.*, button.number);
            to_number.* = to_number.* / button.number;
            print("after divide %\n", to_number.*);
        }
        case .number;
        {
            if to_number.* == 0
            {
                to_number.* = button.number;
            }
            else
            {
                number_string := tprint("%%", to_number.*, button.number);
                to_number.* = string_to_int(number_string);
            }
        }
        case .replace;
        {
            number_string := tprint("%", to_number.*);
            replace_from := tprint("%", button.number);
            replace_to := tprint("%", button.second_number);

            number_string = replace(number_string, replace_from, replace_to);

            print("before replace % by rule % -> %\n", to_number.*, button.number, button.second_number);
            to_number.* = string_to_int(number_string);
            print("after replace %\n", to_number.*);
        }
        case .backspace;
        {
            if to_number.* < 10
            {
                print("backspace % to 0\n", to_number.*);
                to_number.* = 0;
            }
            else
            {
                print("before backspace %\n", to_number.*);
                number_string := tprint("%", to_number.*);
                number_string = slice(number_string, 0, number_string.count - 1);
                to_number.* = string_to_int(number_string);
                print("after backspace %\n", to_number.*);
            }
        }
        case .oct;
        {
            octal := tprint("%", formatInt(to_number.*, base = 8));
            print("as decimal %, as octal %\n", to_number.*, octal);
            to_number.* = string_to_int(octal, base = 10);
        }
    }
}

Instruction_Type :: enum
{
    unknown;
    number;
    multiply;
    divide;
    replace;
    oct;
    backspace;
    nothing;
}

Button :: struct
{
    type := Instruction_Type.unknown;
    number := -1;
    second_number := -1;
}

main :: ()
{
    defer report_memory_leaks();
    defer reset_temporary_storage();

    buttons_content, ok := read_entire_file("button_list.txt");
    defer free(buttons_content);
    if !ok
    {
        log_error("failed to find button list text file");
        exit(1);
    }

    instructions := split(buttons_content, " ");
    defer array_free(instructions);
    buttons := NewArray(instructions.count + 1, Button);
    defer array_free(buttons);
    for i : 0..instructions.count - 1
    {
        mark := get_temporary_storage_mark();
        defer set_temporary_storage_mark(mark);
        push_allocator(temp);

        instruction := instructions[i];
        occurence_count : int;
        instruction, occurence_count = replace(instruction, "[", "");
        defer free(instruction);
        instruction, occurence_count = replace(instruction, "]", "");
        defer free(instruction);

        if contains(instruction, "oct")
        {
            buttons[i].type = .oct;
        }
        else if contains(instruction, "bksp")
        {
            buttons[i].type = .backspace;
        }
        else if contains(instruction, "->")
        {
            button := *buttons[i];
            button.type = .replace;
            numbers := split(instruction, "->");
            defer array_free(numbers);
            button.number = string_to_int(numbers[0]);
            button.second_number = string_to_int(numbers[1]);
        }
        else if contains(instruction, "*")
        {
            button := *buttons[i];
            button.type = .multiply;
            instruction, occurence_count = replace(instruction, "*", "");
            defer free(instruction);
            button.number = string_to_int(instruction);
        }
        else if contains(instruction, "/")
        {
            button := *buttons[i];
            button.type = .divide;
            instruction, occurence_count = replace(instruction, "/", "");
            defer free(instruction);
            button.number = string_to_int(instruction);
        }
        else
        {
            button := *buttons[i];
            button.type = .number;
            button.number = string_to_int(instruction);
        }
    }
    buttons[buttons.count - 1].type = .nothing;

    print("split content into %\n", instructions.count);
    print("parsed buttons %", buttons);

    // value, count
    values_counted : Table(int, int);
    defer table_reset(*values_counted);
    permutation_count := buttons.count;

    for button_one : buttons
    {
        current := 0;
        before_second := 0;
        before_third := 0;
        apply_button(button_one, *current);
        before_second = current;
        for button_two : buttons
        {
            apply_button(button_two, *current);
            before_third = current;
            for button_three : buttons
            {
                apply_button(button_three, *current);

                count := table_find_pointer(*values_counted, current);
                current_count := 0;
                if count
                {
                    count.* = count.* + 1;
                    current_count = count.*;
                }
                else
                {
                    table_add(*values_counted, current, 1);
                    current_count = 1;
                }

                print(tprint("instructions % % % gave value % which is present % times\n", get_button_instruction_string(button_one), get_button_instruction_string(button_two), get_button_instruction_string(button_three), current, current_count));

                current = before_third;
            }

            current = before_second;
        }
    }

    sum := 0;
    for count, value : values_counted
    {
        previous := sum;
        sum += value;
        print("value % is present % times, adding to sum from % to %\n", value, count, previous, sum);
    }
    print("their sum is %\n", sum);

    // Exploring all possible values
    seen : [..] int;
    defer array_free(seen);
    queue : [..] int;
    defer array_free(queue);
    head := 0;

    array_add(*queue, 0);
    array_add(*seen, 0);

    while head < queue.count
    {
        current := queue[head];
        head += 1;

        for button : buttons
        {
            next := current;
            apply_button(button, *next);

            was_found := array_find(seen, next);
            if was_found
            {
                continue;
            }

            if next > 9999
            {
                continue;
            }

            array_add(*queue, next);
            array_add(*seen, next);
        }
    }

    unlimited_sum := 0;
    for found_value : queue
    {
        print("found value %\n", found_value);
        unlimited_sum += found_value;
    }

    print("found values count %, sum %", queue.count, unlimited_sum);
}