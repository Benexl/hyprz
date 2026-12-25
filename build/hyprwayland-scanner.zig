const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
};

const version = "\"0.4.6\"";
pub fn addExecutable(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprwayland-scanner", .{});

    const exe = b.addExecutable(.{
        .name = "hyprwayland-scanner",
        .root_module = b.createModule(.{
            .target = options.target,
            .optimize = options.optimize,
            .link_libcpp = false,
        }),
    });

    exe.root_module.addCSourceFile(.{
        .file = upstream.path("src/main.cpp"),
        .language = .cpp,
        .flags = &.{"-std=c++23"},
    });
    exe.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16"));
    exe.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16/x86_64-pc-linux-gnu"));
    exe.root_module.addCMacro("SCANNER_VERSION", version);

    exe.root_module.linkSystemLibrary("stdc++", .{});
    exe.root_module.linkSystemLibrary("pugixml", .{});

    return exe;
}
