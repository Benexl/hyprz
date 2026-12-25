const std = @import("std");

/// Link system libstdc++ and add its headers.
///
/// Zig special-cases "stdc++" in linkSystemLibrary (treats it as link_libcpp => libc++),
/// so we link the resolved libstdc++ object by path instead.
pub fn add(b: *std.Build, mod: *std.Build.Module) void {
    const lib_path = std.mem.trim(u8, b.run(&.{ "c++", "-print-file-name=libstdc++.so" }), " \r\n");
    mod.addObjectFile(.{ .cwd_relative = lib_path });

    const ver = std.mem.trim(u8, b.run(&.{ "c++", "-dumpversion" }), " \r\n");
    const major = std.mem.sliceTo(ver, '.');
    const include_root = b.fmt("/usr/include/c++/{s}", .{major});
    const include_target = b.fmt("/usr/include/c++/{s}/x86_64-pc-linux-gnu", .{major});

    mod.addSystemIncludePath(.{ .cwd_relative = include_root });
    mod.addSystemIncludePath(.{ .cwd_relative = include_target });
}
