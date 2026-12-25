const std = @import("std");

const Hyprproject = enum {
    @"--hyprland",
    @"--hyprtoolkit",
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();

    const args = try init.minimal.args.toSlice(arena);

    if (args.len < 2) @panic("Expected hyprproject flag read tools/generate_shader_includes.zig");
    const hyprproject = std.meta.stringToEnum(Hyprproject, args[1]) orelse @panic("Unknown hyprproject file please read tools/generate_shader_includes.zig");

    if (args.len < 3) @panic("Expected shader dir path as input");
    const shaders_dir_path = args[2];

    if (args.len < 4) @panic("Expected output dir path as input");
    const output_dir_path = args[3];

    var output_dir = try std.Io.Dir.cwd().openDir(io, output_dir_path, .{});
    defer output_dir.close(io);

    const shaders_file = try output_dir.createFile(io, "Shaders.hpp", .{});
    defer shaders_file.close(io);

    var buffer: [4096]u8 = undefined;
    var shaders_writer = shaders_file.writer(io, &buffer);
    const w = &shaders_writer.interface;

    switch (hyprproject) {
        .@"--hyprland" => try w.writeAll(
            \\#pragma once
            \\#include <algorithm>
            \\#include <array>
            \\#include <string_view>
            \\#include <utility>
            \\inline constexpr auto SHADERS = [](auto shaders) {
            \\std::ranges::sort(shaders, {}, [](auto pair) { return pair.first; });
            \\return shaders;
            \\}(std::to_array<std::pair<std::string_view, std::string_view>>({
            \\
        ),
        .@"--hyprtoolkit" => try w.writeAll(
            \\#pragma once
            \\#include <map>
            \\static const std::map<std::string, std::string> SHADERS = {
            \\
        ),
    }

    const shaders_dir = try std.Io.Dir.cwd().openDir(io, shaders_dir_path, .{ .iterate = true });
    defer shaders_dir.close(io);

    var shaders_dir_iterator = shaders_dir.iterate();

    while (try shaders_dir_iterator.next(io)) |entry| if (entry.kind == .file) {
        {
            const shader_inc_file = try output_dir.createFile(
                io,
                try arena.print("{s}.inc", .{entry.name}),
                .{},
            );
            defer shader_inc_file.close(io);

            var buf: [4096]u8 = undefined;
            var shader_inc_writer = shader_inc_file.writer(io, &buf);
            const writer = &shader_inc_writer.interface;

            try writer.writeAll(
                \\R"#(
            );
            const shader_contents = try shaders_dir.readFileAlloc(io, entry.name, arena, .limited(1024 * 1024));
            try writer.writeAll(shader_contents);
            try writer.writeAll(
                \\)#"
                \\
            );

            try writer.flush();
        }

        try w.print("{{\"{s}\",\n", .{entry.name});
        try w.print("#include \"./{s}.inc\"\n", .{entry.name});
        try w.writeAll("},\n");
    };

    switch (hyprproject) {
        .@"--hyprland" => try w.writeAll("}));\n"),
        .@"--hyprtoolkit" => try w.writeAll("};\n"),
    }

    try w.flush();
}
