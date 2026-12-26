// adapted from https://github.com/allyourcodebase/harfbuzz
const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("harfbuzz", .{});

    const lib = b.addLibrary(.{
        .name = "harfbuzz",
        .linkage = options.linkage,
        .root_module = b.createModule(.{
            .target = options.target,
            .optimize = options.optimize,
            .link_libc = true,
            .link_libcpp = false,
        }),
    });
    @import("../libstdcpp.zig").add(b, lib);
    lib.root_module.addIncludePath(upstream.path("src"));

    lib.root_module.addCSourceFile(.{
        .file = upstream.path("src/harfbuzz.cc"),
        .flags = &.{
            "-DHAVE_STDBOOL_H",
            // libstdc++ headers are added via -I (before Zig's /usr/include -isystem),
            // so suppress diagnostic pragmas and GCC <cmath> constexpr checks on them.
            "-DHB_NO_PRAGMA_GCC_DIAGNOSTIC",
            "-Wno-invalid-constexpr",
        },
    });
    lib.installHeadersDirectory(
        upstream.path("src"),
        "harfbuzz",
        .{ .include_extensions = &.{".h"} },
    );

    return lib;
}
