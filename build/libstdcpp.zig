const std = @import("std");
const mem = std.mem;

pub const Options = struct {
    cxx_compiler: []const u8 = "c++",
    static: bool = false,
};

/// Link the system libstdc++ and add its C++ header search paths.
///
/// Mirrors how Zig's own `build.zig` links a system C++ standard library
/// (`addCmakeCfgOptionsToExe` / `addCxxKnownPath`):
/// - resolves `libstdc++.{so,a}` with `<cxx> -print-file-name=...`
/// - enables `allow_so_scripts` in case the resolved path is a linker script
/// - adds the resolved file via `addObjectFile`
/// - links `unwind` on Linux (and `gcc_eh` where Zig does for static/illumos)
/// - discovers system C++ include paths via `<cxx> -E -Wp,-v -xc++ /dev/null`
///   (the TODO noted in Zig's `addCxxKnownPath`, needed here because we compile
///   C++ sources directly with Clang rather than linking prebuilt libraries).
pub fn add(b: *std.Build, compile: *std.Build.Step.Compile) void {
    addOptions(b, compile, .{});
}

pub fn addOptions(b: *std.Build, compile: *std.Build.Step.Compile, options: Options) void {
    const mod = compile.root_module;
    const target = &mod.resolved_target.?.result;

    // Previously implied by `link_libcpp = true`.
    mod.link_libc = true;

    const lib_suffix = if (options.static) target.staticLibSuffix()[1..] else target.dynamicLibSuffix()[1..];
    const lib_name = b.fmt("libstdc++.{s}", .{lib_suffix});

    switch (target.os.tag) {
        .linux => {
            addCxxKnownPath(b, compile, options.cxx_compiler, lib_name) catch |err| switch (err) {
                error.RequiredLibraryNotFound => {
                    mod.link_libcpp = true;
                    return;
                },
            };
            mod.linkSystemLibrary("unwind", .{});
        },
        .netbsd, .dragonfly => {
            addCxxKnownPath(b, compile, options.cxx_compiler, lib_name) catch |err| std.debug.panic(
                "failed to locate {s}: {t}",
                .{ lib_name, err },
            );
            if (options.static) {
                const eh_name = b.fmt("libgcc_eh.{s}", .{lib_suffix});
                addCxxKnownPath(b, compile, options.cxx_compiler, eh_name) catch |err| std.debug.panic(
                    "failed to locate {s}: {t}",
                    .{ eh_name, err },
                );
            }
        },
        .illumos => {
            addCxxKnownPath(b, compile, options.cxx_compiler, lib_name) catch |err| std.debug.panic(
                "failed to locate {s}: {t}",
                .{ lib_name, err },
            );
            const eh_name = b.fmt("libgcc_eh.{s}", .{lib_suffix});
            addCxxKnownPath(b, compile, options.cxx_compiler, eh_name) catch |err| std.debug.panic(
                "failed to locate {s}: {t}",
                .{ eh_name, err },
            );
        },
        .haiku => {
            addCxxKnownPath(b, compile, options.cxx_compiler, lib_name) catch |err| std.debug.panic(
                "failed to locate {s}: {t}",
                .{ lib_name, err },
            );
        },
        else => {},
    }

    addCxxIncludePaths(b, mod, options.cxx_compiler);
}

fn addCxxKnownPath(
    b: *std.Build,
    compile: *std.Build.Step.Compile,
    cxx_compiler: []const u8,
    objname: []const u8,
) error{RequiredLibraryNotFound}!void {
    if (!std.process.can_spawn) return error.RequiredLibraryNotFound;

    const path_padded = b.run(&.{
        cxx_compiler,
        b.fmt("-print-file-name={s}", .{objname}),
    });
    var tokenizer = mem.tokenizeAny(u8, path_padded, "\r\n");
    const path_unpadded = tokenizer.next() orelse return error.RequiredLibraryNotFound;
    if (mem.eql(u8, path_unpadded, objname)) {
        std.debug.print("Unable to determine path to {s}\n", .{objname});
        return error.RequiredLibraryNotFound;
    }

    // By default, explicit library paths are not checked for being linker scripts,
    // but libstdc++ / libc++ may be one, so force all inputs to be checked.
    compile.allow_so_scripts = true;
    compile.root_module.addObjectFile(.{ .cwd_relative = path_unpadded });
}

fn addCxxIncludePaths(
    b: *std.Build,
    mod: *std.Build.Module,
    cxx_compiler: []const u8,
) void {
    if (!std.process.can_spawn) return;

    const result = std.process.run(b.graph.arena, b.graph.io, .{
        .argv = &.{ cxx_compiler, "-E", "-Wp,-v", "-xc++", "/dev/null" },
    }) catch |err| std.debug.panic("failed to query C++ include paths from {s}: {t}", .{ cxx_compiler, err });

    var in_search_list = false;
    var lines = mem.tokenizeAny(u8, result.stderr, "\r\n");
    while (lines.next()) |line| {
        if (mem.eql(u8, line, "#include <...> search starts here:")) {
            in_search_list = true;
            continue;
        }
        if (mem.eql(u8, line, "End of search list.")) {
            break;
        }
        if (!in_search_list) continue;

        const dir = mem.trim(u8, line, " \t");
        if (dir.len == 0) continue;
        // Only add the C++ standard library include directories so GCC's
        // internal C/builtin headers don't shadow Clang's or Zig's libc headers.
        // Use addIncludePath (-I) rather than addSystemIncludePath (-isystem):
        // Zig appends user -isystem dirs after its libc /usr/include, which
        // breaks `#include_next <stdlib.h>` inside libstdc++'s <cstdlib>.
        if (mem.indexOf(u8, dir, "/c++/") != null or mem.endsWith(u8, dir, "/c++")) {
            mod.addIncludePath(.{ .cwd_relative = dir });
        }
    }
}
