const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

const version = "\"0.8.0\"";
pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprtoolkit", .{});

    const lib = b.addLibrary(.{
        .name = "hyprtoolkit",
        .root_module = b.createModule(.{
            .target = options.target,
            .optimize = options.optimize,
            .link_libcpp = false,
        }),
        .linkage = options.linkage,
    });

    // hyprland expects the generated files to be in its root dir and hardcodes relative paths so we have to create a copy
    const wf = b.addWriteFiles();
    const hyprdir = wf.getDirectory();
    const src_dir = wf.addCopyDirectory(upstream.path("src"), "src", .{
        .include_extensions = &.{
            ".h",    ".hpp",  ".c",    ".cpp",
            ".glsl", ".frag", ".vert",
        },
    });
    const includes_dir = wf.addCopyDirectory(upstream.path("include"), "include", .{
        .include_extensions = &.{
            ".h",    ".hpp",  ".c",    ".cpp",
            ".glsl", ".frag", ".vert",
        },
    });
    const protocols_dir = hyprdir.path(b, "protocols");

    // generate shaders
    const tool_generate_shader_includes = b.addExecutable(.{
        .name = "generate-shader-includes",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/generate_shader_includes.zig"),
            .target = options.target,
            .optimize = options.optimize,
        }),
    });
    const gen_shaders = b.addRunArtifact(tool_generate_shader_includes);
    gen_shaders.addArg("--hyprtoolkit");
    gen_shaders.addDirectoryArg2(upstream.path("./src/renderer/gl/shaders/glsl"), .{});
    const shaders_output = gen_shaders.addOutputDirectoryArg2("shaders", .{});
    _ = wf.addCopyDirectory(shaders_output, "src/renderer/shaders", .{});
    lib.step.dependOn(&gen_shaders.step);

    lib.root_module.addCSourceFiles(.{
        .root = upstream.path(""),
        .files = files,
        .language = .cpp,
        .flags = cflags,
    });

    // generate protocol files
    const hyprwayland_scanner = @import("hyprwayland-scanner.zig").addExecutable(b, .{
        .target = options.target,
        .optimize = options.optimize,
    });

    const hyprwayland_scanner_args: []const struct {
        args: []const []const u8,
        path: std.Build.LazyPath,
    } = &.{
        // system
        .{ .args = &.{ "--wayland-enums", "--client" }, .path = b.graph.cwdRelativePath("/usr/share/wayland/wayland.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/xdg-shell/xdg-shell.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/xdg-output/xdg-output-unstable-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/linux-dmabuf/linux-dmabuf-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/viewporter/viewporter.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-foreign-toplevel-list/ext-foreign-toplevel-list-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-image-capture-source/ext-image-capture-source-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/tablet/tablet-v2.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/text-input/text-input-unstable-v3.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/staging/linux-drm-syncobj/linux-drm-syncobj-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml") },
        .{ .args = &.{"--client"}, .path = upstream.path("protocols/wlr-layer-shell-unstable-v1.xml") },
    };

    for (hyprwayland_scanner_args) |cmd| {
        const run = b.addRunArtifact(hyprwayland_scanner);
        run.addArgs(cmd.args);
        run.addFileArg2(cmd.path, .{});
        const dir = run.addOutputDirectoryArg2("protocols", .{});
        _ = wf.addCopyDirectory(dir, "protocols", .{
            .include_extensions = &.{ ".cpp", ".hpp" },
        });
    }

    lib.root_module.addCSourceFiles(.{
        .root = protocols_dir,
        .files = &.{
            "wayland.cpp",
            "xdg-shell.cpp",
            "xdg-output-unstable-v1.cpp",
            "linux-dmabuf-v1.cpp",
            "fractional-scale-v1.cpp",
            "viewporter.cpp",
            "cursor-shape-v1.cpp",
            "ext-session-lock-v1.cpp",
            "ext-foreign-toplevel-list-v1.cpp",
            "ext-image-capture-source-v1.cpp",
            "ext-image-copy-capture-v1.cpp",
            "tablet-v2.cpp",
            "text-input-unstable-v3.cpp",
            "linux-drm-syncobj-v1.cpp",
            "wlr-layer-shell-unstable-v1.cpp",
            "keyboard-shortcuts-inhibit-unstable-v1.cpp",
            "xdg-decoration-unstable-v1.cpp",
        },
        .language = .cpp,
        .flags = cflags,
    });
    lib.root_module.addIncludePath(protocols_dir);
    lib.root_module.addIncludePath(src_dir);
    lib.root_module.addIncludePath(includes_dir);

    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16"));
    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16/x86_64-pc-linux-gnu"));
    lib.root_module.addCMacro("HYPRTOOLKIT_VERSION", version);
    // lib.root_module.addCMacro("HYPRLAND_DEBUG", version);

    const hyprutils = @import("hyprutils.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
        .linkage = options.linkage,
    });
    lib.root_module.linkLibrary(hyprutils);

    const aquamarine = @import("aquamarine.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
        .linkage = options.linkage,
    });
    lib.root_module.linkLibrary(aquamarine);

    const hyprgraphics = @import("hyprgraphics.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
        .linkage = options.linkage,
    });
    lib.root_module.linkLibrary(hyprgraphics);

    for (system_libs) |system_lib| {
        lib.root_module.linkSystemLibrary(system_lib, .{});
    }

    lib.installHeadersDirectory(upstream.path("include/hyprtoolkit"), "hyprtoolkit", .{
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
    "-DHT_HIDDEN=public",
    "-Wno-missing-braces",
};

const files: []const []const u8 = &.{
    "src/core/AnimationManager.cpp",
    "src/core/Backend.cpp",
    "src/core/BackendContext.cpp",
    "src/core/EmbeddedBackend.cpp",
    "src/core/Input.cpp",
    "src/core/InternalBackend.cpp",
    "src/core/Logger.cpp",
    "src/core/Markup.cpp",
    "src/core/platforms/WaylandPlatform.cpp",
    "src/dnd/UriList.cpp",
    "src/dnd/WaylandDataOffer.cpp",
    "src/dnd/WaylandDragSource.cpp",
    "src/element/Element.cpp",
    "src/element/button/Builder.cpp",
    "src/element/button/Button.cpp",
    "src/element/canvas/Builder.cpp",
    "src/element/canvas/Canvas.cpp",
    "src/element/checkbox/Builder.cpp",
    "src/element/checkbox/Checkbox.cpp",
    "src/element/checkbox/Checkmark.cpp",
    "src/element/columnLayout/Builder.cpp",
    "src/element/columnLayout/ColumnLayout.cpp",
    "src/element/combobox/Builder.cpp",
    "src/element/combobox/Combobox.cpp",
    "src/element/combobox/DropdownHandle.cpp",
    "src/element/image/Builder.cpp",
    "src/element/image/Image.cpp",
    "src/element/line/Builder.cpp",
    "src/element/line/Line.cpp",
    "src/element/null/Builder.cpp",
    "src/element/null/Null.cpp",
    "src/element/progressBar/Builder.cpp",
    "src/element/progressBar/ProgressBar.cpp",
    "src/element/radioGroup/RadioGroup.cpp",
    "src/element/rectangle/Builder.cpp",
    "src/element/rectangle/Rectangle.cpp",
    "src/element/rowLayout/Builder.cpp",
    "src/element/rowLayout/RowLayout.cpp",
    "src/element/scrollArea/Builder.cpp",
    "src/element/scrollArea/ScrollArea.cpp",
    "src/element/slider/Builder.cpp",
    "src/element/slider/Slider.cpp",
    "src/element/spinbox/Builder.cpp",
    "src/element/spinbox/Spinbox.cpp",
    "src/element/spinbox/SpinboxAngle.cpp",
    "src/element/spinbox/SpinboxSpinner.cpp",
    "src/element/text/Builder.cpp",
    "src/element/text/Text.cpp",
    "src/element/textbox/Builder.cpp",
    "src/element/textbox/Textbox.cpp",
    "src/helpers/Clipboard.cpp",
    "src/helpers/DamageRing.cpp",
    "src/helpers/Env.cpp",
    "src/helpers/Format.cpp",
    "src/helpers/PipeIO.cpp",
    "src/helpers/Timer.cpp",
    "src/helpers/Transform.cpp",
    "src/helpers/UTF8.cpp",
    "src/layout/Positioner.cpp",
    "src/output/WaylandOutput.cpp",
    "src/palette/Color.cpp",
    "src/palette/ConfigManager.cpp",
    "src/palette/Gradient.cpp",
    "src/palette/Palette.cpp",
    "src/renderer/Polygon.cpp",
    "src/renderer/gl/Framebuffer.cpp",
    "src/renderer/gl/GLTexture.cpp",
    "src/renderer/gl/OpenGL.cpp",
    "src/renderer/gl/Renderbuffer.cpp",
    "src/renderer/gl/Shader.cpp",
    "src/renderer/gl/Sync.cpp",
    "src/renderer/sync/SyncTimeline.cpp",
    "src/resource/AnimatedImage.cpp",
    "src/resource/AsyncCallback.cpp",
    "src/resource/assetCache/AssetCache.cpp",
    "src/resource/assetCache/AssetCacheEntry.cpp",
    "src/resource/assetCache/TextCache.cpp",
    "src/screencopy/ScreencopyFormat.cpp",
    "src/screencopy/WaylandScreencopyFrame.cpp",
    "src/screencopy/WaylandScreencopySession.cpp",
    "src/sessionLock/WaylandSessionLock.cpp",
    "src/system/DesktopMethods.cpp",
    "src/system/IconStylesheet.cpp",
    "src/system/Icons.cpp",
    "src/system/SystemIcon.cpp",
    "src/types/FontSizeType.cpp",
    "src/types/SizeType.cpp",
    "src/window/Builder.cpp",
    "src/window/ContextMenu.cpp",
    "src/window/EmbeddedSurface.cpp",
    "src/window/IWaylandWindow.cpp",
    "src/window/OptionList.cpp",
    "src/window/ToolkitWindow.cpp",
    "src/window/WaylandLayer.cpp",
    "src/window/WaylandLockSurface.cpp",
    "src/window/WaylandPopup.cpp",
    "src/window/WaylandWindow.cpp",
};

const system_libs: []const []const u8 = &.{
    "stdc++",
    "EGL",
    "GLESv2",
    "wayland-client",
    "drm",
    "pixman-1",
    "pangocairo-1.0",
    "cairo",
    "pango-1.0",
    "gbm",
    "xkbcommon",
    "iniparser",
    // absl deps, a pain
    "absl_raw_hash_set",
    "absl_cord",
    "absl_cordz_info",
    "absl_cord_internal",
    "absl_cordz_functions",
    "absl_cordz_handle",
    "absl_crc_cord_state",
    "absl_crc32c",
    "absl_crc_internal",
    "absl_base_cpu_detect",
    "absl_str_format_internal",
    "absl_hash",
    "absl_city",
    "absl_hashtablez_sampler",
    "absl_exponential_biased",
    "absl_synchronization",
    "absl_graphcycles_internal",
    "absl_kernel_timeout_internal",
    "absl_stacktrace",
    "absl_symbolize",
    "absl_debugging_internal",
    "absl_demangle_internal",
    "absl_demangle_rust",
    "absl_decode_rust_punycode",
    "absl_utf8_for_code_point",
    "absl_malloc_internal",
    "absl_tracing_internal",
    "absl_time",
    "absl_civil_time",
    "absl_strings",
    "absl_strings_internal",
    "absl_int128",
    "absl_base",
    // "abrt",
    "absl_spinlock_wait",
    "absl_source_location",
    "absl_time_zone",
    "absl_throw_delegate",
    "absl_raw_logging_internal",
    "absl_log_severity",
    "absl_hardening",
};
