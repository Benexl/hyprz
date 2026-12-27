const std = @import("std");

const version = "\"0.57.0\"";
pub fn build(b: *std.Build) void {
    const target = b.graph.host;
    const optimize = b.standardOptimizeOption(.{});

    const upstream = b.dependency("hyprland", .{});

    // hyprland expects the generated files to be in its root dir and hardcodes relative paths so we have to create a copy
    const hyprdir_wf = b.addWriteFiles();
    const hyprdir = hyprdir_wf.getDirectory();

    const hyprsrc_dir = hyprdir_wf.addCopyDirectory(upstream.path("src"), "src", .{
        .include_extensions = &.{
            ".h",    ".hpp",  ".c",    ".cpp",
            ".glsl", ".frag", ".vert",
        },
    });

    const hyprprotocols_dir = hyprdir_wf.addCopyDirectory(upstream.path("protocols"), "protocols", .{ .include_extensions = &.{ ".h", ".hpp", ".c", ".cpp" } });

    _ = hyprdir_wf.add("src/version.h",
        \\#pragma once
        \\#define GIT_COMMIT_HASH    "unknown"
        \\#define GIT_BRANCH         "unknown"
        \\#define GIT_COMMIT_MESSAGE "unknown"
        \\#define GIT_COMMIT_DATE    "unknown"
        \\#define GIT_DIRTY          "unknown"
        \\#define GIT_TAG            "unknown"
        \\#define GIT_COMMITS        "0"
        \\#define AQUAMARINE_VERSION "0.16.0"
        \\#define AQUAMARINE_VERSION_MAJOR 0
        \\#define AQUAMARINE_VERSION_MINOR 16
        \\#define AQUAMARINE_VERSION_PATCH 0
        \\#define HYPRUTILS_VERSION    "0.14.5"
        \\#define HYPRCURSOR_VERSION   "0.1.14"
        \\#define HYPRGRAPHICS_VERSION "0.8.0"
    );

    _ = hyprdir_wf.addCopyFile(upstream.path("example/hyprland.lua"), "example/hyprland.lua");

    const exe = b.addExecutable(.{
        .name = "hyprland",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libcpp = false,
        }),
    });
    @import("build/libstdcpp.zig").add(b, exe);
    exe.root_module.addCMacro("HYPRLAND_VERSION", version);

    const tool_generate_shader_includes = b.addExecutable(.{
        .name = "generate-shader-includes",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/generate_shader_includes.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    const gen_shaders = b.addRunArtifact(tool_generate_shader_includes);
    gen_shaders.addArg("--hyprland");
    gen_shaders.addDirectoryArg2(upstream.path("src/render/shaders/glsl"), .{});
    const shaders_output = gen_shaders.addOutputDirectoryArg2("shaders", .{});
    _ = hyprdir_wf.addCopyDirectory(shaders_output, "src/render/shaders", .{});
    exe.step.dependOn(&gen_shaders.step);

    exe.root_module.addCSourceFiles(.{
        .root = hyprdir,
        .files = files,
        .language = .cpp,
        .flags = cflags,
    });

    // generate protocol files
    const hyprwayland_scanner = @import("build/hyprwayland-scanner.zig").addExecutable(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprwayland_scanner);

    const hyprland_protocols = b.dependency("hyprland-protocols", .{});
    const hyprwayland_scanner_args: []const struct {
        args: []const []const u8,
        path: std.Build.LazyPath,
    } = &.{
        // system: wayland
        .{ .args = &.{"--wayland-enums"}, .path = b.graph.cwdRelativePath("/usr/share/wayland/wayland.xml") },

        // system: wayland-protocols (43)
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/text-input/text-input-unstable-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/tearing-control/tearing-control-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/xdg-output/xdg-output-unstable-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/relative-pointer/relative-pointer-unstable-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/alpha-modifier/alpha-modifier-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-foreign-toplevel-list/ext-foreign-toplevel-list-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/pointer-gestures/pointer-gestures-unstable-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/text-input/text-input-unstable-v3.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/pointer-constraints/pointer-constraints-unstable-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/tablet/tablet-v2.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/presentation-time/presentation-time.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/xdg-shell/xdg-shell.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/xwayland-shell/xwayland-shell-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/viewporter/viewporter.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/linux-dmabuf/linux-dmabuf-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/drm-lease/drm-lease-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/linux-drm-syncobj/linux-drm-syncobj-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/xdg-dialog/xdg-dialog-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/single-pixel-buffer/single-pixel-buffer-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/security-context/security-context-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/content-type/content-type-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/color-management/color-management-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/color-representation/color-representation-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/xdg-toplevel-tag/xdg-toplevel-tag-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/xdg-system-bell/xdg-system-bell-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-workspace/ext-workspace-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-data-control/ext-data-control-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/pointer-warp/pointer-warp-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/fifo/fifo-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/commit-timing/commit-timing-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-image-capture-source/ext-image-capture-source-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml") },
        .{ .args = &.{}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-background-effect/ext-background-effect-v1.xml") },

        // upstream local protocols (14)
        .{ .args = &.{}, .path = upstream.path("protocols/wlr-screencopy-unstable-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/wlr-gamma-control-unstable-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/wlr-foreign-toplevel-management-unstable-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/wlr-output-power-management-unstable-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/virtual-keyboard-unstable-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/wlr-virtual-pointer-unstable-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/input-method-unstable-v2.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/wlr-output-management-unstable-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/kde-server-decoration.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/vicinae-hotkey-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/xx-hotkey-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/wlr-data-control-unstable-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/wlr-layer-shell-unstable-v1.xml") },
        .{ .args = &.{}, .path = upstream.path("protocols/wayland-drm.xml") },

        // hyprland-protocols (9)
        .{ .args = &.{}, .path = hyprland_protocols.path("protocols/hyprland-global-shortcuts-v1.xml") },
        .{ .args = &.{}, .path = hyprland_protocols.path("protocols/hyprland-toplevel-export-v1.xml") },
        .{ .args = &.{}, .path = hyprland_protocols.path("protocols/hyprland-focus-grab-v1.xml") },
        .{ .args = &.{}, .path = hyprland_protocols.path("protocols/hyprland-ctm-control-v1.xml") },
        .{ .args = &.{}, .path = hyprland_protocols.path("protocols/hyprland-surface-v1.xml") },
        .{ .args = &.{}, .path = hyprland_protocols.path("protocols/hyprland-lock-notify-v1.xml") },
        .{ .args = &.{}, .path = hyprland_protocols.path("protocols/hyprland-toplevel-mapping-v1.xml") },
        .{ .args = &.{}, .path = hyprland_protocols.path("protocols/hyprland-workspace-image-capture-source-v1.xml") },
        .{ .args = &.{}, .path = hyprland_protocols.path("protocols/hyprland-input-capture-v1.xml") },
    };

    for (hyprwayland_scanner_args) |cmd| {
        const run = b.addRunArtifact(hyprwayland_scanner);
        run.addArgs(cmd.args);
        run.addFileArg2(cmd.path, .{});
        const dir = run.addOutputDirectoryArg2("protocols", .{});
        _ = hyprdir_wf.addCopyDirectory(dir, "protocols", .{
            .include_extensions = &.{ ".cpp", ".hpp", ".h", ".c" },
        });
    }

    exe.root_module.addCSourceFiles(.{
        .root = hyprdir,
        .files = generated_protocol_files,
        .language = .cpp,
        .flags = cflags,
    });

    // add includes
    exe.root_module.addIncludePath(hyprsrc_dir);
    exe.root_module.addIncludePath(hyprprotocols_dir);

    // system include paths
    exe.root_module.addSystemIncludePath(
        b.graph.cwdRelativePath("/usr/include/libei-1.0"),
    );

    // link external deps
    const harfbuzz = @import("build/external/harfbuzz.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(harfbuzz);
    exe.root_module.linkLibrary(harfbuzz);

    const muparser = @import("build/external/muparser.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(muparser);
    exe.root_module.linkLibrary(muparser);

    const re2 = @import("build/external/re2.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(re2);
    exe.root_module.linkLibrary(re2);

    // link other hyprprojects
    const hyprutils = @import("build/hyprutils.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprutils);
    exe.root_module.linkLibrary(hyprutils);

    const hyprgraphics = @import("build/hyprgraphics.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprgraphics);
    exe.root_module.linkLibrary(hyprgraphics);

    const hyprcursor = @import("build/hyprcursor.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprcursor);
    exe.root_module.linkLibrary(hyprcursor);

    const hyprcursor_util = @import("build/hyprcursor.zig").addExecutable(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprcursor_util);

    const aquamarine = @import("build/aquamarine.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(aquamarine);
    exe.root_module.linkLibrary(aquamarine);

    const hyprtoolkit = @import("build/hyprtoolkit.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprtoolkit);
    exe.root_module.linkLibrary(hyprtoolkit);

    const hyprtoolkit_lua = @import("build/hyprtoolkit-lua.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprtoolkit_lua);
    exe.root_module.linkLibrary(hyprtoolkit_lua);

    for (system_libs) |system_lib| {
        exe.root_module.linkSystemLibrary(system_lib, .{});
    }
    b.installArtifact(exe);

    // Build hyprctl
    const hyprctl_upstream = upstream.path("hyprctl");

    const hyprctl_wf = b.addWriteFiles();
    const hyprctl_dir = hyprctl_wf.getDirectory();
    const hyprctl_src = hyprctl_wf.addCopyDirectory(hyprctl_upstream.path(b, "src"), "src", .{ .include_extensions = &.{ ".h", ".hpp", ".c", ".cpp" } });

    const hyprctl = b.addExecutable(.{
        .name = "hyprctl",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libcpp = false,
        }),
    });
    @import("build/libstdcpp.zig").add(b, hyprctl);

    hyprctl.root_module.addCSourceFiles(.{
        .root = hyprctl_dir,
        .files = &.{
            "hw-protocols/hyprpaper_core-client.cpp",
            "src/hyprpaper/Hyprpaper.cpp",
            "src/main.cpp",
        },
        .language = .cpp,
        .flags = &.{"-std=c++26"},
    });

    const hyprwire = @import("build/hyprwire.zig");
    const hyprwire_mod = hyprwire.addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprwire_mod);

    const hyprwire_exe = hyprwire.addExecutable(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprwire_exe);

    const hyprctl_run_generate_protocols = b.addRunArtifact(hyprwire_exe);
    hyprctl_run_generate_protocols.addArgs(&.{"--client"});
    hyprctl_run_generate_protocols.addFileArg2(hyprctl_upstream.path(b, "hw-protocols/hyprpaper_core.xml"), .{});
    const hyprctl_protocols = hyprctl_wf.addCopyDirectory(
        hyprctl_run_generate_protocols.addOutputDirectoryArg2("hw-protocols", .{}),
        "hw-protocols",
        .{ .include_extensions = &.{ ".cpp", ".hpp", ".h", ".c" } },
    );
    hyprctl.step.dependOn(&hyprctl_run_generate_protocols.step);
    hyprctl.step.dependOn(&hyprctl_wf.step);

    hyprctl.root_module.addIncludePath(hyprctl_src);
    hyprctl.root_module.addIncludePath(hyprctl_protocols);

    hyprctl.root_module.linkLibrary(re2);
    hyprctl.root_module.linkLibrary(hyprutils);
    hyprctl.root_module.linkLibrary(hyprwire_mod);

    hyprctl.root_module.linkSystemLibrary("readline", .{});

    b.installArtifact(hyprctl);

    // Build hyprpm
    const hyprpm_upstream = upstream.path("hyprpm");

    const hyprpm_wf = b.addWriteFiles();
    const hyprpm_dir = hyprpm_wf.getDirectory();
    const hyprpm_src = hyprpm_wf.addCopyDirectory(hyprpm_upstream.path(b, "src"), "src", .{ .include_extensions = &.{ ".h", ".hpp", ".c", ".cpp" } });

    const hyprpm = b.addExecutable(.{
        .name = "hyprpm",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libcpp = false,
        }),
    });
    @import("build/libstdcpp.zig").add(b, hyprpm);

    hyprpm.root_module.addCSourceFiles(.{
        .root = hyprpm_dir,
        .files = &.{
            "src/main.cpp",
            "src/core/DataState.cpp",
            "src/core/HyprlandSocket.cpp",
            "src/core/Manifest.cpp",
            "src/core/Plugin.cpp",
            "src/core/PluginManager.cpp",
            "src/helpers/Sys.cpp",
            "src/progress/CProgressBar.cpp",
        },
        .language = .cpp,
        .flags = &.{ "-std=c++23", "-Wno-narrowing" },
    });
    hyprpm.step.dependOn(&hyprpm_wf.step);

    hyprpm.root_module.addIncludePath(hyprpm_src);

    hyprpm.root_module.linkLibrary(hyprutils);

    hyprpm.root_module.linkSystemLibrary("tomlplusplus", .{});

    b.installArtifact(hyprpm);

    // Build start
    const start_upstream = upstream.path("start");

    const start_wf = b.addWriteFiles();
    const start_dir = start_wf.getDirectory();
    const start_src = start_wf.addCopyDirectory(start_upstream.path(b, "src"), "src", .{ .include_extensions = &.{ ".h", ".hpp", ".c", ".cpp" } });

    const start = b.addExecutable(.{
        .name = "start",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libcpp = false,
        }),
    });
    @import("build/libstdcpp.zig").add(b, start);

    start.root_module.addCSourceFiles(.{
        .root = start_dir,
        .files = &.{
            "src/core/Instance.cpp",
            "src/helpers/Nix.cpp",
            "src/main.cpp",
        },
        .language = .cpp,
        .flags = &.{ "-std=c++26", "-Wno-narrowing" },
    });
    start.step.dependOn(&start_wf.step);

    start.root_module.addIncludePath(start_src);

    start.root_module.linkLibrary(hyprutils);

    b.installArtifact(start);
}

const cflags: []const []const u8 = &.{
    "-std=c++26",
    "-Wall",
    "-Wextra",
    "-Wpedantic",
    "-Wno-keyword-macro",
    "-Wno-missing-braces",
    "-Wno-unused-result",
    "-Wno-unused-parameter",
    "-Wno-unused-value",
    "-Wno-missing-field-initializers",
    "-Wno-narrowing",
    "-Wno-pointer-arith",
    "-frtti",
    "-include",
    "src/pch/pch.hpp",
};

const files: []const []const u8 = &.{
    "src/Compositor.cpp",
    "src/animation/AnimationManager.cpp",
    "src/animation/WorkspaceAnimationController.cpp",
    "src/anr/ANRManager.cpp",
    "src/bell/BellPlayer.cpp",
    "src/bell/impl/Canberra.cpp",
    "src/bell/impl/RotatingPlayerThread.cpp",
    "src/config/ConfigManager.cpp",
    "src/config/ConfigValue.cpp",
    "src/config/lua/ConfigManager.cpp",
    "src/config/lua/LuaBindings.cpp",
    "src/config/lua/LuaCaller.cpp",
    "src/config/lua/LuaEventHandler.cpp",
    "src/config/lua/LuaRef.cpp",
    "src/config/lua/LuaToolkit.cpp",
    "src/config/lua/bindings/Check.cpp",
    "src/config/lua/bindings/LuaBindingsConfigRules.cpp",
    "src/config/lua/bindings/LuaBindingsDispatcherUtils.cpp",
    "src/config/lua/bindings/LuaBindingsDispatchers.cpp",
    "src/config/lua/bindings/LuaBindingsInternal.cpp",
    "src/config/lua/bindings/LuaBindingsNotification.cpp",
    "src/config/lua/bindings/LuaBindingsQuery.cpp",
    "src/config/lua/bindings/LuaBindingsRegistration.cpp",
    "src/config/lua/bindings/LuaBindingsToplevel.cpp",
    "src/config/lua/decoration/LuaDecorationProvider.cpp",
    "src/config/lua/layout/LuaLayoutContext.cpp",
    "src/config/lua/layout/LuaLayoutProvider.cpp",
    "src/config/lua/layout/LuaLayoutTarget.cpp",
    "src/config/lua/objects/LuaDevice.cpp",
    "src/config/lua/objects/LuaEventSubscription.cpp",
    "src/config/lua/objects/LuaGroup.cpp",
    "src/config/lua/objects/LuaKeybind.cpp",
    "src/config/lua/objects/LuaLayerRule.cpp",
    "src/config/lua/objects/LuaLayerSurface.cpp",
    "src/config/lua/objects/LuaMonitor.cpp",
    "src/config/lua/objects/LuaNotification.cpp",
    "src/config/lua/objects/LuaTimer.cpp",
    "src/config/lua/objects/LuaWindow.cpp",
    "src/config/lua/objects/LuaWindowRule.cpp",
    "src/config/lua/objects/LuaWorkspace.cpp",
    "src/config/lua/objects/LuaWorkspaceRule.cpp",
    "src/config/lua/types/LuaConfigBool.cpp",
    "src/config/lua/types/LuaConfigColor.cpp",
    "src/config/lua/types/LuaConfigCorners.cpp",
    "src/config/lua/types/LuaConfigCssGap.cpp",
    "src/config/lua/types/LuaConfigExpressionVec2.cpp",
    "src/config/lua/types/LuaConfigFloat.cpp",
    "src/config/lua/types/LuaConfigFontWeight.cpp",
    "src/config/lua/types/LuaConfigGradient.cpp",
    "src/config/lua/types/LuaConfigInt.cpp",
    "src/config/lua/types/LuaConfigString.cpp",
    "src/config/lua/types/LuaConfigUtils.cpp",
    "src/config/lua/types/LuaConfigValue.cpp",
    "src/config/lua/types/LuaConfigVec2.cpp",
    "src/config/shared/actions/ConfigActions.cpp",
    "src/config/shared/animation/AnimationTree.cpp",
    "src/config/shared/complex/CornersData.cpp",
    "src/config/shared/inotify/ConfigWatcher.cpp",
    "src/config/shared/monitor/MonitorRule.cpp",
    "src/config/shared/monitor/MonitorRuleManager.cpp",
    "src/config/shared/monitor/Parser.cpp",
    "src/config/shared/parserUtils/ParserUtils.cpp",
    "src/config/shared/rounding/Rounding.cpp",
    "src/config/shared/workspace/WorkspaceRule.cpp",
    "src/config/shared/workspace/WorkspaceRuleManager.cpp",
    "src/config/supplementary/executor/Executor.cpp",
    "src/config/supplementary/jeremy/Jeremy.cpp",
    "src/config/supplementary/propRefresher/PropRefresher.cpp",
    "src/config/values/ConfigValues.cpp",
    "src/config/values/types/BoolValue.cpp",
    "src/config/values/types/ColorValue.cpp",
    "src/config/values/types/CornersValue.cpp",
    "src/config/values/types/CssGapValue.cpp",
    "src/config/values/types/ExpressionVec2Value.cpp",
    "src/config/values/types/FloatValue.cpp",
    "src/config/values/types/FontWeightValue.cpp",
    "src/config/values/types/GradientValue.cpp",
    "src/config/values/types/IValue.cpp",
    "src/config/values/types/IntValue.cpp",
    "src/config/values/types/StringValue.cpp",
    "src/config/values/types/Vec2Value.cpp",
    "src/debug/Overlay.cpp",
    "src/debug/crash/CrashReporter.cpp",
    "src/debug/crash/SignalSafe.cpp",
    "src/debug/log/Logger.cpp",
    "src/desktop/history/WindowHistoryTracker.cpp",
    "src/desktop/history/WorkspaceHistoryTracker.cpp",
    "src/desktop/reserved/ReservedArea.cpp",
    "src/desktop/rule/Engine.cpp",
    "src/desktop/rule/Rule.cpp",
    "src/desktop/rule/layerRule/LayerRule.cpp",
    "src/desktop/rule/layerRule/LayerRuleApplicator.cpp",
    "src/desktop/rule/layerRule/LayerRuleEffectContainer.cpp",
    "src/desktop/rule/matchEngine/BoolMatchEngine.cpp",
    "src/desktop/rule/matchEngine/IntMatchEngine.cpp",
    "src/desktop/rule/matchEngine/MatchEngine.cpp",
    "src/desktop/rule/matchEngine/RegexMatchEngine.cpp",
    "src/desktop/rule/matchEngine/TagMatchEngine.cpp",
    "src/desktop/rule/matchEngine/WorkspaceMatchEngine.cpp",
    "src/desktop/rule/windowRule/WindowRule.cpp",
    "src/desktop/rule/windowRule/WindowRuleApplicator.cpp",
    "src/desktop/rule/windowRule/WindowRuleEffectContainer.cpp",
    "src/desktop/state/Fadeout.cpp",
    "src/desktop/state/FadingOutState.cpp",
    "src/desktop/state/FloatState.cpp",
    "src/desktop/state/FocusState.cpp",
    "src/desktop/state/GlobalWindowController.cpp",
    "src/desktop/state/LayerFadeout.cpp",
    "src/desktop/state/LayerState.cpp",
    "src/desktop/state/OtherViewState.cpp",
    "src/desktop/state/PopupFadeout.cpp",
    "src/desktop/state/ViewHitTester.cpp",
    "src/desktop/state/ViewQuery.cpp",
    "src/desktop/state/ViewState.cpp",
    "src/desktop/state/ViewStateTracker.cpp",
    "src/desktop/state/WindowFadeout.cpp",
    "src/desktop/state/WindowQuery.cpp",
    "src/desktop/state/WindowState.cpp",
    "src/desktop/view/GlobalViewMethods.cpp",
    "src/desktop/view/Group.cpp",
    "src/desktop/view/LayerSurface.cpp",
    "src/desktop/view/Popup.cpp",
    "src/desktop/view/SessionLock.cpp",
    "src/desktop/view/Subsurface.cpp",
    "src/desktop/view/View.cpp",
    "src/desktop/view/WLSurface.cpp",
    "src/desktop/view/animationControllers/LayerSurfaceAnimationController.cpp",
    "src/desktop/view/animationControllers/PopupAnimationController.cpp",
    "src/desktop/view/animationControllers/WindowAnimationController.cpp",
    "src/desktop/view/focusable/Focusable.cpp",
    "src/desktop/view/popup/PopupBackend.cpp",
    "src/desktop/view/popup/WaylandPopupBackend.cpp",
    "src/desktop/view/surfaceTree/PopupOwner.cpp",
    "src/desktop/view/surfaceTree/SubsurfaceOwner.cpp",
    "src/desktop/view/types/AlphaModifiable.cpp",
    "src/desktop/view/types/Geometric.cpp",
    "src/desktop/view/types/GeometricAnimated.cpp",
    "src/desktop/view/types/GeometricMovableAnimated.cpp",
    "src/desktop/view/types/GeometricMovableStatic.cpp",
    "src/desktop/view/types/GeometricStatic.cpp",
    "src/desktop/view/window/FloatingOffset.cpp",
    "src/desktop/view/window/WaylandBackend.cpp",
    "src/desktop/view/window/Window.cpp",
    "src/desktop/view/window/WindowBackend.cpp",
    "src/desktop/view/window/WindowCornerGeometry.cpp",
    "src/desktop/view/window/WindowEffectsController.cpp",
    "src/desktop/view/window/WindowFullscreenPolicy.cpp",
    "src/desktop/view/window/WindowGeometry.cpp",
    "src/desktop/view/window/WindowGroupMembership.cpp",
    "src/desktop/view/window/WindowMetadata.cpp",
    "src/desktop/view/window/WindowPresentation.cpp",
    "src/desktop/view/window/WindowStateTracker.cpp",
    "src/desktop/view/window/WindowSwallowController.cpp",
    "src/desktop/view/window/X11Backend.cpp",
    "src/devices/IHID.cpp",
    "src/devices/IKeyboard.cpp",
    "src/devices/IPointer.cpp",
    "src/devices/ITouch.cpp",
    "src/devices/Keyboard.cpp",
    "src/devices/Mouse.cpp",
    "src/devices/Tablet.cpp",
    "src/devices/TouchDevice.cpp",
    "src/devices/VirtualKeyboard.cpp",
    "src/devices/VirtualPointer.cpp",
    "src/errorOverlay/Overlay.cpp",
    "src/event/EventBus.cpp",
    "src/eventLoop/EventLoopManager.cpp",
    "src/eventLoop/EventLoopTimer.cpp",
    "src/fullscreen/FullscreenController.cpp",
    "src/fullscreen/handler/FullscreenHandler.cpp",
    "src/helpers/AsyncDialogBox.cpp",
    "src/helpers/CMType.cpp",
    "src/helpers/Color.cpp",
    "src/helpers/DeformableMesh.cpp",
    "src/helpers/Drm.cpp",
    "src/helpers/Format.cpp",
    "src/helpers/MainLoopExecutor.cpp",
    "src/helpers/MiscFunctions.cpp",
    "src/helpers/MotionBlur.cpp",
    "src/helpers/SdDaemon.cpp",
    "src/helpers/SystemInfo.cpp",
    "src/helpers/TagKeeper.cpp",
    "src/helpers/TransferFunction.cpp",
    "src/helpers/WLClasses.cpp",
    "src/helpers/cm/ColorManagement.cpp",
    "src/helpers/cm/ICC.cpp",
    "src/helpers/env/Env.cpp",
    "src/helpers/fs/FsUtils.cpp",
    "src/helpers/math/CornerRadii.cpp",
    "src/helpers/math/Direction.cpp",
    "src/helpers/math/Expression.cpp",
    "src/helpers/math/Math.cpp",
    "src/helpers/memory/ManagerRegistry.cpp",
    "src/helpers/sync/SyncReleaser.cpp",
    "src/helpers/sync/SyncTimeline.cpp",
    "src/helpers/time/Time.cpp",
    "src/helpers/time/Timer.cpp",
    "src/hotkeys/Hotkey.cpp",
    "src/hotkeys/Manager.cpp",
    "src/hyprtoolkit/EventLoop.cpp",
    "src/hyprtoolkit/Host.cpp",
    "src/i18n/Engine.cpp",
    "src/init/Managers.cpp",
    "src/init/initHelpers.cpp",
    "src/input/BorderIconDirection.cpp",
    "src/input/Eis.cpp",
    "src/input/IdleInhibitor.cpp",
    "src/input/InputManager.cpp",
    "src/input/InputMethodPopup.cpp",
    "src/input/InputMethodRelay.cpp",
    "src/input/PointerConstraintController.cpp",
    "src/input/PointerConstraintState.cpp",
    "src/input/Tablets.cpp",
    "src/input/TextInput.cpp",
    "src/input/Touch.cpp",
    "src/input/UnifiedWorkspaceSwipeGesture.cpp",
    "src/input/trackpad/TrackpadGestures.cpp",
    "src/input/trackpad/gestures/CloseGesture.cpp",
    "src/input/trackpad/gestures/CursorZoomGesture.cpp",
    "src/input/trackpad/gestures/FloatGesture.cpp",
    "src/input/trackpad/gestures/FullscreenGesture.cpp",
    "src/input/trackpad/gestures/ITrackpadGesture.cpp",
    "src/input/trackpad/gestures/LuaFunctionGesture.cpp",
    "src/input/trackpad/gestures/MoveGesture.cpp",
    "src/input/trackpad/gestures/ResizeGesture.cpp",
    "src/input/trackpad/gestures/ScrollMoveGesture.cpp",
    "src/input/trackpad/gestures/SpecialWorkspaceGesture.cpp",
    "src/input/trackpad/gestures/WorkspaceSwipeGesture.cpp",
    "src/ipc/s1/Commands.cpp",
    "src/ipc/s1/S1.cpp",
    "src/ipc/s1/Unix.cpp",
    "src/ipc/s2/S2.cpp",
    "src/ipc/s2/Unix.cpp",
    "src/keybinds/Bind.cpp",
    "src/keybinds/InputState.cpp",
    "src/keybinds/Key.cpp",
    "src/keybinds/Manager.cpp",
    "src/keybinds/MatchResolver.cpp",
    "src/keybinds/Registry.cpp",
    "src/keybinds/Resolver.cpp",
    "src/layout/LayoutManager.cpp",
    "src/layout/algorithm/Algorithm.cpp",
    "src/layout/algorithm/FloatingAlgorithm.cpp",
    "src/layout/algorithm/ModeAlgorithm.cpp",
    "src/layout/algorithm/floating/default/DefaultFloatingAlgorithm.cpp",
    "src/layout/algorithm/tiled/dwindle/DwindleAlgorithm.cpp",
    "src/layout/algorithm/tiled/master/MasterAlgorithm.cpp",
    "src/layout/algorithm/tiled/monocle/MonocleAlgorithm.cpp",
    "src/layout/algorithm/tiled/scrolling/ScrollTapeController.cpp",
    "src/layout/algorithm/tiled/scrolling/ScrollingAlgorithm.cpp",
    "src/layout/algorithm/tiled/scrolling/ScrollingFullscreenHandler.cpp",
    "src/layout/space/Space.cpp",
    "src/layout/supplementary/DragController.cpp",
    "src/layout/supplementary/WorkspaceAlgoMatcher.cpp",
    "src/layout/target/Target.cpp",
    "src/layout/target/WindowGeometry.cpp",
    "src/layout/target/WindowGroupTarget.cpp",
    "src/layout/target/WindowTarget.cpp",
    "src/main.cpp",
    "src/nag/DonationNagManager.cpp",
    "src/nag/VersionKeeperManager.cpp",
    "src/nag/WelcomeManager.cpp",
    "src/notification/Notification.cpp",
    "src/notification/NotificationOverlay.cpp",
    "src/output/DamageRing.cpp",
    "src/output/Monitor.cpp",
    "src/output/MonitorFrameScheduler.cpp",
    "src/output/MonitorResources.cpp",
    "src/output/MonitorScale.cpp",
    "src/output/MonitorWindowTransaction.cpp",
    "src/output/MonitorZoomController.cpp",
    "src/output/OutputCommitCoordinator.cpp",
    "src/output/WorkBufferPool.cpp",
    "src/permissions/DynamicPermissionManager.cpp",
    "src/plugins/HookSystem.cpp",
    "src/plugins/PluginAPI.cpp",
    "src/plugins/PluginSystem.cpp",
    "src/pointer/PointerController.cpp",
    "src/pointer/PointerManager.cpp",
    "src/pointer/PointerTransformer.cpp",
    "src/pointer/cursor/CursorManager.cpp",
    "src/pointer/cursor/CursorShape.cpp",
    "src/pointer/cursor/CursorShapeOverrideController.cpp",
    "src/pointer/cursor/XCursorManager.cpp",
    "src/protocols/AlphaModifier.cpp",
    "src/protocols/BackgroundEffect.cpp",
    "src/protocols/CTMControl.cpp",
    "src/protocols/ColorManagement.cpp",
    "src/protocols/ColorRepresentation.cpp",
    "src/protocols/CommitTiming.cpp",
    "src/protocols/ContentType.cpp",
    "src/protocols/CursorShape.cpp",
    "src/protocols/DRMLease.cpp",
    "src/protocols/DRMSyncobj.cpp",
    "src/protocols/DataDeviceWlr.cpp",
    "src/protocols/ExtDataDevice.cpp",
    "src/protocols/ExtWorkspace.cpp",
    "src/protocols/Fifo.cpp",
    "src/protocols/FocusGrab.cpp",
    "src/protocols/ForeignToplevel.cpp",
    "src/protocols/ForeignToplevelWlr.cpp",
    "src/protocols/FractionalScale.cpp",
    "src/protocols/GammaControl.cpp",
    "src/protocols/GlobalShortcuts.cpp",
    "src/protocols/Hotkey.cpp",
    "src/protocols/HyprlandSurface.cpp",
    "src/protocols/IdleInhibit.cpp",
    "src/protocols/IdleNotify.cpp",
    "src/protocols/ImageCaptureSource.cpp",
    "src/protocols/ImageCopyCapture.cpp",
    "src/protocols/InputCapture.cpp",
    "src/protocols/InputMethodV2.cpp",
    "src/protocols/LayerShell.cpp",
    "src/protocols/LinuxDMABUF.cpp",
    "src/protocols/LockNotify.cpp",
    "src/protocols/MesaDRM.cpp",
    "src/protocols/OutputManagement.cpp",
    "src/protocols/OutputPower.cpp",
    "src/protocols/PointerConstraints.cpp",
    "src/protocols/PointerGestures.cpp",
    "src/protocols/PointerWarp.cpp",
    "src/protocols/PresentationTime.cpp",
    "src/protocols/PrimarySelection.cpp",
    "src/protocols/ProtocolManager.cpp",
    "src/protocols/RelativePointer.cpp",
    "src/protocols/Screencopy.cpp",
    "src/protocols/SecurityContext.cpp",
    "src/protocols/ServerDecorationKDE.cpp",
    "src/protocols/SessionLock.cpp",
    "src/protocols/ShortcutsInhibit.cpp",
    "src/protocols/SinglePixel.cpp",
    "src/protocols/Tablet.cpp",
    "src/protocols/TearingControl.cpp",
    "src/protocols/TextInputV1.cpp",
    "src/protocols/TextInputV3.cpp",
    "src/protocols/ToplevelExport.cpp",
    "src/protocols/ToplevelMapping.cpp",
    "src/protocols/Viewporter.cpp",
    "src/protocols/VirtualKeyboard.cpp",
    "src/protocols/VirtualPointer.cpp",
    "src/protocols/WaylandProtocol.cpp",
    "src/protocols/XDGActivation.cpp",
    "src/protocols/XDGBell.cpp",
    "src/protocols/XDGDecoration.cpp",
    "src/protocols/XDGDialog.cpp",
    "src/protocols/XDGForeignV2.cpp",
    "src/protocols/XDGOutput.cpp",
    "src/protocols/XDGShell.cpp",
    "src/protocols/XDGTag.cpp",
    "src/protocols/XWaylandShell.cpp",
    "src/protocols/XXHotkey.cpp",
    "src/protocols/core/Compositor.cpp",
    "src/protocols/core/DataDevice.cpp",
    "src/protocols/core/Output.cpp",
    "src/protocols/core/Seat.cpp",
    "src/protocols/core/Shm.cpp",
    "src/protocols/core/Subcompositor.cpp",
    "src/protocols/types/Buffer.cpp",
    "src/protocols/types/ContentType.cpp",
    "src/protocols/types/DMABuffer.cpp",
    "src/protocols/types/DataDevice.cpp",
    "src/protocols/types/SurfaceState.cpp",
    "src/protocols/types/SurfaceStateQueue.cpp",
    "src/protocols/types/WLBuffer.cpp",
    "src/render/AsyncResourceGatherer.cpp",
    "src/render/Context.cpp",
    "src/render/ElementRenderer.cpp",
    "src/render/Framebuffer.cpp",
    "src/render/GLRenderer.cpp",
    "src/render/OpenGL.cpp",
    "src/render/Renderbuffer.cpp",
    "src/render/Renderer.cpp",
    "src/render/SceneResources.cpp",
    "src/render/Shader.cpp",
    "src/render/ShaderLoader.cpp",
    "src/render/SurfaceBufferUse.cpp",
    "src/render/SurfaceDamage.cpp",
    "src/render/SurfaceGeometry.cpp",
    "src/render/SyncFDManager.cpp",
    "src/render/Texture.cpp",
    "src/render/WindowRenderPresentation.cpp",
    "src/render/decorations/AnimatedDecorationGradient.cpp",
    "src/render/decorations/BorderGeometry.cpp",
    "src/render/decorations/CHyprBorderDecoration.cpp",
    "src/render/decorations/CHyprDropShadowDecoration.cpp",
    "src/render/decorations/CHyprGroupBarDecoration.cpp",
    "src/render/decorations/CHyprInnerGlowDecoration.cpp",
    "src/render/decorations/CHyprToolkitDecoration.cpp",
    "src/render/decorations/DecorationPositioner.cpp",
    "src/render/decorations/IHyprWindowDecoration.cpp",
    "src/render/decorations/ToolkitDecorationController.cpp",
    "src/render/gl/GLElementRenderer.cpp",
    "src/render/gl/GLFramebuffer.cpp",
    "src/render/gl/GLRenderbuffer.cpp",
    "src/render/gl/GLTexture.cpp",
    "src/render/gl/blur/Acrylic.cpp",
    "src/render/gl/blur/Aurora.cpp",
    "src/render/gl/blur/BlurAnimationClock.cpp",
    "src/render/gl/blur/Drops.cpp",
    "src/render/gl/blur/Factory.cpp",
    "src/render/gl/blur/FluidJar.cpp",
    "src/render/gl/blur/Glass.cpp",
    "src/render/gl/blur/Haze.cpp",
    "src/render/gl/blur/HeatShimmer.cpp",
    "src/render/gl/blur/Kawase.cpp",
    "src/render/gl/blur/Material.cpp",
    "src/render/gl/blur/Prism.cpp",
    "src/render/gl/blur/Provider.cpp",
    "src/render/gl/blur/Ripple.cpp",
    "src/render/gl/blur/Water.cpp",
    "src/render/pass/BackdropScopePassElement.cpp",
    "src/render/pass/BorderPassElement.cpp",
    "src/render/pass/ClearPassElement.cpp",
    "src/render/pass/FramebufferElement.cpp",
    "src/render/pass/InnerGlowPassElement.cpp",
    "src/render/pass/Pass.cpp",
    "src/render/pass/PassElement.cpp",
    "src/render/pass/PreBlurElement.cpp",
    "src/render/pass/RectPassElement.cpp",
    "src/render/pass/RendererHintsPassElement.cpp",
    "src/render/pass/ShadowPassElement.cpp",
    "src/render/pass/SurfacePassElement.cpp",
    "src/render/pass/TexPassElement.cpp",
    "src/render/pass/TextureMatteElement.cpp",
    "src/render/pass/TransformedWindowPassElement.cpp",
    "src/render/scene/MonitorScene.cpp",
    "src/render/scene/SceneSelection.cpp",
    "src/render/transformer/MotionBlurTransformer.cpp",
    "src/render/transformer/Transformer.cpp",
    "src/render/transformer/TransformerList.cpp",
    "src/render/transformer/WobbleTransformer.cpp",
    "src/screenshare/CursorshareSession.cpp",
    "src/screenshare/ScreenshareFrame.cpp",
    "src/screenshare/ScreenshareManager.cpp",
    "src/screenshare/ScreenshareSession.cpp",
    "src/screenshare/WorkspaceCaptureSource.cpp",
    "src/seat/SeatManager.cpp",
    "src/sessionLock/SessionLockManager.cpp",
    "src/state/FallbackState.cpp",
    "src/state/MonitorLayoutController.cpp",
    "src/state/MonitorPositionController.cpp",
    "src/state/MonitorQuery.cpp",
    "src/state/MonitorQueryCore.cpp",
    "src/state/MonitorState.cpp",
    "src/state/MonitorStateTracker.cpp",
    "src/state/workspace/LifecyclePolicy.cpp",
    "src/state/workspace/LifecyclePolicyAdapter.cpp",
    "src/state/workspace/PlacementController.cpp",
    "src/state/workspace/Query.cpp",
    "src/state/workspace/Resolver.cpp",
    "src/state/workspace/State.cpp",
    "src/state/workspace/StateTracker.cpp",
    "src/token/TokenManager.cpp",
    "src/workspace/AbstractWorkspace.cpp",
    "src/workspace/HLWorkspace.cpp",
    "src/workspace/RegularWorkspace.cpp",
    "src/workspace/SpecialWorkspace.cpp",
    "src/workspace/WorkspaceWindowFocusTracker.cpp",
    "src/workspace/filter/WorkspaceFilter.cpp",
    "src/workspace/filter/WorkspaceFilterHL.cpp",
    "src/workspace/filter/statement/DisplayNamePrefixStatement.cpp",
    "src/workspace/filter/statement/DisplayNameSuffixStatement.cpp",
    "src/workspace/filter/statement/FullscreenStatement.cpp",
    "src/workspace/filter/statement/IDStatement.cpp",
    "src/workspace/filter/statement/MonitorStatement.cpp",
    "src/workspace/filter/statement/NamedAddressableNameStatement.cpp",
    "src/workspace/filter/statement/NamedStatement.cpp",
    "src/workspace/filter/statement/RangeStatement.cpp",
    "src/workspace/filter/statement/SpecialAddressableNameStatement.cpp",
    "src/workspace/filter/statement/SpecialStatement.cpp",
    "src/workspace/filter/statement/WindowCountStatement.cpp",
    "src/workspace/query/Query.cpp",
    "src/xwayland/Coord.cpp",
    "src/xwayland/Dnd.cpp",
    "src/xwayland/Server.cpp",
    "src/xwayland/XDataSource.cpp",
    "src/xwayland/XSurface.cpp",
    "src/xwayland/XWM.cpp",
    "src/xwayland/XWayland.cpp",
};

const generated_protocol_files: []const []const u8 = &.{
    // system: wayland + wayland-protocols
    "protocols/wayland.cpp",
    "protocols/text-input-unstable-v1.cpp",
    "protocols/tearing-control-v1.cpp",
    "protocols/fractional-scale-v1.cpp",
    "protocols/xdg-output-unstable-v1.cpp",
    "protocols/cursor-shape-v1.cpp",
    "protocols/idle-inhibit-unstable-v1.cpp",
    "protocols/relative-pointer-unstable-v1.cpp",
    "protocols/xdg-decoration-unstable-v1.cpp",
    "protocols/alpha-modifier-v1.cpp",
    "protocols/ext-foreign-toplevel-list-v1.cpp",
    "protocols/pointer-gestures-unstable-v1.cpp",
    "protocols/keyboard-shortcuts-inhibit-unstable-v1.cpp",
    "protocols/text-input-unstable-v3.cpp",
    "protocols/pointer-constraints-unstable-v1.cpp",
    "protocols/xdg-foreign-unstable-v2.cpp",
    "protocols/xdg-activation-v1.cpp",
    "protocols/ext-idle-notify-v1.cpp",
    "protocols/ext-session-lock-v1.cpp",
    "protocols/tablet-v2.cpp",
    "protocols/presentation-time.cpp",
    "protocols/xdg-shell.cpp",
    "protocols/primary-selection-unstable-v1.cpp",
    "protocols/xwayland-shell-v1.cpp",
    "protocols/viewporter.cpp",
    "protocols/linux-dmabuf-v1.cpp",
    "protocols/drm-lease-v1.cpp",
    "protocols/linux-drm-syncobj-v1.cpp",
    "protocols/xdg-dialog-v1.cpp",
    "protocols/single-pixel-buffer-v1.cpp",
    "protocols/security-context-v1.cpp",
    "protocols/content-type-v1.cpp",
    "protocols/color-management-v1.cpp",
    "protocols/color-representation-v1.cpp",
    "protocols/xdg-toplevel-tag-v1.cpp",
    "protocols/xdg-system-bell-v1.cpp",
    "protocols/ext-workspace-v1.cpp",
    "protocols/ext-data-control-v1.cpp",
    "protocols/pointer-warp-v1.cpp",
    "protocols/fifo-v1.cpp",
    "protocols/commit-timing-v1.cpp",
    "protocols/ext-image-capture-source-v1.cpp",
    "protocols/ext-image-copy-capture-v1.cpp",
    "protocols/ext-background-effect-v1.cpp",

    // upstream local protocols
    "protocols/wlr-screencopy-unstable-v1.cpp",
    "protocols/wlr-gamma-control-unstable-v1.cpp",
    "protocols/wlr-foreign-toplevel-management-unstable-v1.cpp",
    "protocols/wlr-output-power-management-unstable-v1.cpp",
    "protocols/virtual-keyboard-unstable-v1.cpp",
    "protocols/wlr-virtual-pointer-unstable-v1.cpp",
    "protocols/input-method-unstable-v2.cpp",
    "protocols/wlr-output-management-unstable-v1.cpp",
    "protocols/kde-server-decoration.cpp",
    "protocols/vicinae-hotkey-v1.cpp",
    "protocols/xx-hotkey-v1.cpp",
    "protocols/wlr-data-control-unstable-v1.cpp",
    "protocols/wlr-layer-shell-unstable-v1.cpp",
    "protocols/wayland-drm.cpp",

    // hyprland-protocols
    "protocols/hyprland-global-shortcuts-v1.cpp",
    "protocols/hyprland-toplevel-export-v1.cpp",
    "protocols/hyprland-focus-grab-v1.cpp",
    "protocols/hyprland-ctm-control-v1.cpp",
    "protocols/hyprland-surface-v1.cpp",
    "protocols/hyprland-lock-notify-v1.cpp",
    "protocols/hyprland-toplevel-mapping-v1.cpp",
    "protocols/hyprland-workspace-image-capture-source-v1.cpp",
    "protocols/hyprland-input-capture-v1.cpp",
};

const system_libs: []const []const u8 = &.{
    "lua5.5",
    "xkbcommon",
    "uuid",
    "wayland-server",
    "cairo",
    "pango-1.0",
    "pangocairo-1.0",
    "gobject-2.0",
    "glib-2.0",
    "pixman-1",
    "Xcursor",
    "drm",
    "input",
    "eis",
    "gbm",
    "gio-2.0",
    "lcms2",
    "canberra",
    "udis86",
    // xwayland deps
    "xcb",
    "xcb-render",
    "xcb-xfixes",
    "xcb-icccm",
    "xcb-composite",
    "xcb-res",
    "xcb-errors",
    // OpenGl deps
    "EGL",
    "GLESv2",
};
