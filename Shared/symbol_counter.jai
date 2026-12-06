#import "Hash_Table";
#import "String";
#import "Basic";

get_repeated_symbols_counted :: (content: *[] string, fill_table: *Table(string, int))
{
    print("content count %\n", content.count);
    for i : 0..content.count - 1
    {
        content_info := (content.*)[i];
        print("found content %\n", content_info);
        value := table_find_pointer(fill_table, content_info);
        if value
        {
            print("found value % again with current count %, incrementing ", content_info, value.*);
            value.* = value.* + 1;
            print("increment result %\n", value.*);
        }
        else
        {
            table_add(fill_table, content_info, 1);
        }
    }
}