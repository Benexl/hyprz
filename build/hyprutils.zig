const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

const version = "\"0.14.5\"";
pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprutils", .{});

    const lib = b.addLibrary(.{
        .name = "hyprutils",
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
        .flags = &.{ "-std=c++26", "-Wno-narrowing" },
    });

    lib.root_module.addIncludePath(upstream.path("src"));

    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16"));
    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16/x86_64-pc-linux-gnu"));
    lib.root_module.addCMacro("HYPRUTILS_VERSION", version);
    // lib.root_module.addCMacro("HYPRLAND_DEBUG", version);

    lib.root_module.linkSystemLibrary("stdc++", .{});
    lib.root_module.linkSystemLibrary("pixman-1", .{});

    lib.installHeadersDirectory(upstream.path("include/hyprutils"), "hyprutils", .{
        .include_extensions = &.{ ".h", ".hpp" },
    });

    return lib;
}

const files: []const []const u8 = &.{
    "src/animation/AnimatedVariable.cpp",
    "src/animation/AnimationConfig.cpp",
    "src/animation/AnimationManager.cpp",
    "src/animation/BezierCurve.cpp",
    "src/animation/Spring.cpp",
    "src/cli/ArgumentParser.cpp",
    "src/cli/Logger.cpp",
    "src/eventLoop/backend/Epoll.cpp",
    "src/eventLoop/EventLoop.cpp",
    "src/eventLoop/Executor.cpp",
    "src/eventLoop/FDSource.cpp",
    "src/eventLoop/Timer.cpp",
    "src/i18n/I18nEngine.cpp",
    "src/i18n/I18nLocale.cpp",
    "src/math/Box.cpp",
    "src/math/Mat3x3.cpp",
    "src/math/Region.cpp",
    "src/math/Vector2D.cpp",
    "src/os/File.cpp",
    "src/os/FileDescriptor.cpp",
    "src/os/Process.cpp",
    "src/os/ProcLock.cpp",
    "src/os/Semaphore.cpp",
    "src/path/Path.cpp",
    "src/signal/Listener.cpp",
    "src/signal/Signal.cpp",
    "src/state/KVStateFileBackend.cpp",
    "src/state/KVStateFile.cpp",
    "src/string/ConstVarList.cpp",
    "src/string/String.cpp",
    "src/string/UTF8.cpp",
    "src/string/VarList2.cpp",
    "src/string/VarList.cpp",
    "src/utils/ScopeGuard.cpp",
};
