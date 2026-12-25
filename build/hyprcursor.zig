const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

const version = "\"0.1.14\"";
pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprcursor", .{});

    const lib = b.addLibrary(.{
        .name = "hyprcursor",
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
            "-Wno-narrowing",
            "-Wno-pointer-arith",
        },
    });

    lib.root_module.addIncludePath(upstream.path("libhyprcursor"));
    lib.root_module.addIncludePath(upstream.path("include"));

    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16"));
    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16/x86_64-pc-linux-gnu"));
    lib.root_module.addCMacro("HYPRCURSOR_VERSION", version);
    // lib.root_module.addCMacro("HYPRLAND_DEBUG", version);

    const hyprutils = @import("hyprutils.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
        .linkage = options.linkage,
    });
    lib.root_module.linkLibrary(hyprutils);

    const hyprlang = @import("hyprlang.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
        .linkage = options.linkage,
    });
    lib.root_module.linkLibrary(hyprlang);

    for (system_libs) |system_lib| {
        lib.root_module.linkSystemLibrary(system_lib, .{});
    }

    lib.installHeadersDirectory(upstream.path("include/hyprcursor"), "hyprcursor", .{
        .include_extensions = &.{ ".h", ".hpp" },
    });

    return lib;
}

pub fn addExecutable(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprcursor", .{});

    const exe = b.addExecutable(.{
        .name = "hyprcursor-util",
        .root_module = b.createModule(.{
            .target = options.target,
            .optimize = options.optimize,
            .link_libcpp = false,
        }),
    });
    exe.root_module.addCSourceFile(.{
        .file = upstream.path("hyprcursor-util/src/main.cpp"),
        .language = .cpp,
        .flags = &.{
            "-std=c++23",
            "-Wall",
            "-Wextra",
            "-Wpedantic",
            "-Wno-unused-parameter",
            "-Wno-unused-value",
            "-Wno-missing-field-initializers",
            "-Wno-narrowing",
            "-Wno-pointer-arith",
        },
    });

    exe.root_module.addCMacro("HYPRCURSOR_VERSION", version);
    exe.root_module.addIncludePath(upstream.path("libhyprcursor"));
    exe.root_module.addIncludePath(upstream.path("include"));

    exe.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16"));
    exe.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16/x86_64-pc-linux-gnu"));
    const lib = addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
    });

    exe.root_module.linkLibrary(lib);

    for (system_libs) |system_lib| {
        exe.root_module.linkSystemLibrary(system_lib, .{});
    }

    return exe;
}

const files: []const []const u8 = &.{
    "libhyprcursor/hyprcursor.cpp",
    "libhyprcursor/hyprcursor_c.cpp",
    "libhyprcursor/manifest.cpp",
    "libhyprcursor/meta.cpp",
    "libhyprcursor/VarList.cpp",
};

const system_libs: []const []const u8 = &.{
    "stdc++",
    "zip",
    "cairo",
    "cairo",
    "rsvg-2",
};
