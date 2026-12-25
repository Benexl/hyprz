const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

const version = "\"0.8.0\"";
pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprlang", .{});

    const lib = b.addLibrary(.{
        .name = "hyprlang",
        .root_module = b.createModule(.{
            .target = options.target,
            .optimize = options.optimize,
            .link_libcpp = false,
        }),
        .linkage = options.linkage,
    });
    lib.root_module.addCSourceFiles(.{
        .root = upstream.path(""),
        .files = files,
        .language = .cpp,
        .flags = &.{
            "-std=c++23",
            "-Wall",
            "-Wextra",
            "-Wpedantic",
            "-Wno-unused-parameter",
            "-Wno-unused-value",
            "-Wno-missing-field-initializers",
            "-Wno-missing-braces",
            "-DHYPRLANG_INTERNAL",
        },
    });

    lib.root_module.addIncludePath(upstream.path("src"));
    lib.root_module.addIncludePath(upstream.path("include"));

    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16"));
    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16/x86_64-pc-linux-gnu"));
    lib.root_module.addCMacro("hyprlang_VERSION", version);
    // lib.root_module.addCMacro("HYPRLAND_DEBUG", version);

    const hyprutils = @import("hyprutils.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
        .linkage = options.linkage,
    });
    lib.root_module.linkLibrary(hyprutils);

    lib.root_module.linkSystemLibrary("stdc++", .{});

    lib.installHeadersDirectory(upstream.path("include"), "hyprlang", .{
        .include_extensions = &.{ ".h", ".hpp" },
    });

    return lib;
}

const files: []const []const u8 = &.{
    "src/common.cpp",
    "src/config.cpp",
};
