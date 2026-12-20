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
            .link_libcpp = true,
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

    lib.root_module.addCMacro("HYPRUTILS_VERSION", version);
    // lib.root_module.addCMacro("HYPRLAND_DEBUG", version);

    lib.root_module.linkSystemLibrary("pixman-1", .{});

    lib.installHeadersDirectory(upstream.path("include/hyprutils"), "hyprutils", .{});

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

const private_headers: []const []const u8 = &.{
    "src/cli/ArgumentParser.hpp",
    "src/cli/Logger.hpp",
    "src/eventLoop/backend/Backend.hpp",
    "src/eventLoop/EventLoop.hpp",
    "src/eventLoop/Executor.hpp",
    "src/eventLoop/FDSource.hpp",
    "src/eventLoop/PostDispatchHook.hpp",
    "src/eventLoop/Timer.hpp",
    "src/i18n/I18nEngine.hpp",
    "src/state/KVStateFile.hpp",
};

const public_headers: []const []const u8 = &.{
    "include/hyprutils/animation/AnimatedVariable.hpp",
    "include/hyprutils/animation/AnimationConfig.hpp",
    "include/hyprutils/animation/AnimationManager.hpp",
    "include/hyprutils/animation/BezierCurve.hpp",
    "include/hyprutils/animation/Spring.hpp",
    "include/hyprutils/cli/ArgumentParser.hpp",
    "include/hyprutils/cli/Logger.hpp",
    "include/hyprutils/eventLoop/EventLoop.hpp",
    "include/hyprutils/eventLoop/EventMask.hpp",
    "include/hyprutils/eventLoop/Executor.hpp",
    "include/hyprutils/eventLoop/FDSource.hpp",
    "include/hyprutils/eventLoop/PostDispatchHook.hpp",
    "include/hyprutils/eventLoop/Timer.hpp",
    "include/hyprutils/i18n/I18nEngine.hpp",
    "include/hyprutils/macros/Enums.hpp",
    "include/hyprutils/math/Box.hpp",
    "include/hyprutils/math/Edges.hpp",
    "include/hyprutils/math/Mat3x3.hpp",
    "include/hyprutils/math/Misc.hpp",
    "include/hyprutils/math/Region.hpp",
    "include/hyprutils/math/Vector2D.hpp",
    "include/hyprutils/memory/Atomic.hpp",
    "include/hyprutils/memory/Casts.hpp",
    "include/hyprutils/memory/ImplBase.hpp",
    "include/hyprutils/memory/SharedPtr.hpp",
    "include/hyprutils/memory/UniquePtr.hpp",
    "include/hyprutils/memory/WeakPtr.hpp",
    "include/hyprutils/misc/HyprAssert.hpp",
    "include/hyprutils/os/FileDescriptor.hpp",
    "include/hyprutils/os/File.hpp",
    "include/hyprutils/os/Process.hpp",
    "include/hyprutils/os/ProcLock.hpp",
    "include/hyprutils/os/Semaphore.hpp",
    "include/hyprutils/path/Path.hpp",
    "include/hyprutils/signal/Listener.hpp",
    "include/hyprutils/signal/Signal.hpp",
    "include/hyprutils/state/KVStateFile.hpp",
    "include/hyprutils/string/ConstVarList.hpp",
    "include/hyprutils/string/Numeric.hpp",
    "include/hyprutils/string/String.hpp",
    "include/hyprutils/string/UTF8.hpp",
    "include/hyprutils/string/VarList2.hpp",
    "include/hyprutils/string/VarList.hpp",
    "include/hyprutils/utils/ScopeGuard.hpp",
};
