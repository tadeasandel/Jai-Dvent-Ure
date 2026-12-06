#import "Basic"()(MEMORY_DEBUGGER=true);
#import "String";
#import "File";

main :: ()
{
    defer report_memory_leaks();

    printer_files, ok := read_entire_file("printer_instructions.txt");
    defer free(printer_files);
    if !ok
    {
        exit(1);
    }

    printer_instructions := split(printer_files, "\n");
    defer array_free(printer_instructions);
    for i : 0..printer_instructions.count - 1
    {
        uncomplete_instruction := printer_instructions[i];
        uncomplete_instructions : [uncomplete_instruction.count]string;
        for y : 0..uncomplete_instruction.count - 1
        {
            uncomplete_instructions[y] = slice(uncomplete_instruction, y, 1);
        }
        instructions_count := 1;
        is_searching_instruction := true;
        // while is_searching_instruction
        // {

        //     instructions_count += 0;
        // }
    }
}