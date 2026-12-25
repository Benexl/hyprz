const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

const version = "\"0.1.0\"";
pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprtoolkit-lua", .{});

    const lib = b.addLibrary(.{
        .name = "hyprtoolkit-lua",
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
        .flags = cflags,
    });

    lib.root_module.addIncludePath(upstream.path("src"));
    lib.root_module.addIncludePath(upstream.path("include"));

    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16"));
    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16/x86_64-pc-linux-gnu"));
    lib.root_module.addCMacro("HYPRTOOLKIT_LUA_VERSION", version);
    lib.root_module.addCMacro("HYPRTOOLKIT_LUA_UPSTREAM_BRANCH", "main");
    // lib.root_module.addCMacro("HYPRLAND_DEBUG", version);

    const hyprtoolkit = @import("hyprtoolkit.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
        .linkage = options.linkage,
    });
    lib.root_module.linkLibrary(hyprtoolkit);

    const hyprutils = @import("hyprutils.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
    });
    lib.root_module.linkLibrary(hyprutils);

    for (system_libs) |system_lib| {
        lib.root_module.linkSystemLibrary(system_lib, .{});
    }

    lib.installHeadersDirectory(upstream.path("include/hyprtoolkit-lua"), "hyprtoolkit-lua", .{
        .include_extensions = &.{ ".h", ".hpp" },
    });

    return lib;
}

const cflags: []const []const u8 = &.{
    "-std=c++23",
    "-Wall",
    "-Wextra",
    "-Wpedantic",
    "-Wno-unused-parameter",
    "-Wno-unused-value",
    "-Wno-missing-field-initializers",
    "-Wno-missing-braces",
};

const files: []const []const u8 = &.{
    "src/LuaBindings.cpp",
    "src/LuaState.cpp",
    "src/bindings/Core.cpp",
    "src/bindings/ElementBuilders.cpp",
    "src/bindings/Elements.cpp",
    "src/bindings/Types.cpp",
    "src/bindings/Window.cpp",
};

const system_libs: []const []const u8 = &.{
    "stdc++",
    "lua5.5",
    "drm",
    "pixman-1",
};
