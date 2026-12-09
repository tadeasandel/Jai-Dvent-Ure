const std = @import("std");
const Io = std.Io;

const Coordinates = struct {
    x: i32 = 0,
    y: i32 = 0,
};

const Lead_Data = struct {
    lead_type: Lead_Type = .between,
    key: []const u8,
    depends_on: std.ArrayList([]u8) = .empty,
    related_coordinates: Coordinates = .{ .x = 0, .y = 0 },
};

const Lead_Type = enum {
    between,
    at,
    offset_of,
};

pub fn main(init: std.process.Init) !void {

    // This is appropriate for anything that lives as long as the process.
    const arena: std.mem.Allocator = init.arena.allocator();

    // Accessing command line arguments:
    const args = try init.minimal.args.toSlice(arena);
    for (args) |arg| {
        std.log.info("arg: {s}", .{arg});
    }

    const io = init.io;
    const contents = try Io.Dir.cwd().readFileAlloc(io, "7/shovel_map.txt", arena, .unlimited);
    var lines = std.mem.splitScalar(u8, contents, '\n');

    // TODO - fill this with the info about the lead
    var lead_map = std.StringHashMap(Lead_Data).init(arena);

    while (lines.next()) |raw_line| {
        const line = std.mem.trimEnd(u8, raw_line, "\r");

        var instructions_array: std.ArrayList([]const u8) = .empty;

        var instructions = std.mem.tokenizeScalar(u8, line, ' ');
        while (instructions.next()) |field| {
            try instructions_array.append(arena, field);
        }

        const key = instructions_array.items[0];

        var lead_type: Lead_Type = .between;

        var lead_data: Lead_Data = .{ .lead_type = Lead_Type.at, .key = key };

        if (std.mem.find(u8, line, "between") != null) {
            lead_type = .between;
        } else if (std.mem.find(u8, line, "at") != null) {
            lead_type = .at;
            const coordinate_data = instructions_array.items[instructions_array.items.len - 1];
            var coordinates = std.mem.splitScalar(u8, coordinate_data, ',');
            var coordinates_array: std.ArrayList([]const u8) = .empty;
            while (coordinates.next()) |field| {
                try coordinates_array.append(arena, field);
            }

            const x: i32 = try std.fmt.parseInt(i32, coordinates_array.items[0], 10);
            const y: i32 = try std.fmt.parseInt(i32, coordinates_array.items[1], 10);
            lead_data.related_coordinates.x = x;
            lead_data.related_coordinates.y = y;
        } else if (std.mem.find(u8, line, "from") != null) {
            lead_type = .offset_of;
        }

        // TODO - fill what this depends on

        try lead_map.put(key, lead_data);

        std.debug.print("found key {s} and lead type {s}, known coords [{d},{d}]\n", .{ key, @tagName(lead_type), lead_data.related_coordinates.x, lead_data.related_coordinates.y });
    }

    var ordered_dependency_leads: std.ArrayList(Lead_Data) = .empty;

    var lead_iterator = lead_map.iterator();
    while (lead_iterator.next()) |entry| {
        // const key = entry.key_ptr.*;
        const value = entry.value_ptr.*;

        // If it does not depend on anything we are good
        // but we should set it to max number
        var depend_index: usize = std.math.maxInt(usize);
        for (value.depends_on.items) |depend_value| {
            for (ordered_dependency_leads.items, 0..) |dependency_lead, lowest_index| {
                if (std.mem.eql(u8, dependency_lead.key, depend_value)) {
                    depend_index = @min(lowest_index, depend_index);
                    break;
                }
            }
        }

        depend_index = @min(depend_index, ordered_dependency_leads.items.len);
        try ordered_dependency_leads.insert(arena, depend_index, value);
    }

    // std.debug.print("found contents {s}\n", .{contents});

    // Stdout is for the actual output of your application, for example if you
    // are implementing gzip, then only the compressed bytes should be sent to
    // stdout, not any debugging messages.
    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    try stdout_writer.flush(); // Don't forget to flush!
}

test "simple test" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(i32) = .empty;
    defer list.deinit(gpa); // Try commenting this out and see if zig detects the memory leak!
    try list.append(gpa, 42);
    try std.testing.expectEqual(@as(i32, 42), list.pop());
}

test "fuzz example" {
    try std.testing.fuzz({}, testOne, .{});
}

fn testOne(context: void, smith: *std.testing.Smith) !void {
    _ = context;
    // Try command `zig build test --fuzz -Doptimize=ReleaseFast` to see if it manages to fail this test case!

    const gpa = std.testing.allocator;
    var list: std.ArrayList(u8) = .empty;
    defer list.deinit(gpa);
    while (!smith.eos()) switch (smith.value(enum { add_data, dup_data })) {
        .add_data => {
            const slice = try list.addManyAsSlice(gpa, smith.value(u4));
            smith.bytes(slice);
        },
        .dup_data => {
            if (list.items.len == 0) continue;
            if (list.items.len > std.math.maxInt(u32)) return error.SkipZigTest;
            const len = smith.valueRangeAtMost(u32, 1, @min(32, list.items.len));
            const off = smith.valueRangeAtMost(u32, 0, @intCast(list.items.len - len));
            try list.appendSlice(gpa, list.items[off..][0..len]);
            try std.testing.expectEqualSlices(
                u8,
                list.items[off..][0..len],
                list.items[list.items.len - len ..],
            );
        },
    };
}
