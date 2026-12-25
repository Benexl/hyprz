const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

const version = "\"0.16.0\"";
pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("aquamarine", .{});

    const lib = b.addLibrary(.{
        .name = "aquamarine",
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

    // generate protocol files
    const hyprwayland_scanner = @import("hyprwayland-scanner.zig").addExecutable(b, .{
        .target = options.target,
        .optimize = options.optimize,
    });
    const protocols_wf = b.addWriteFiles();

    const hyprwayland_scanner_args: []const struct {
        args: []const []const u8,
        path: std.Build.LazyPath,
    } = &.{
        // system
        .{ .args = &.{ "--wayland-enums", "--client" }, .path = b.graph.cwdRelativePath("/usr/share/wayland/wayland.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/xdg-shell/xdg-shell.xml") },
        .{ .args = &.{"--client"}, .path = b.graph.cwdRelativePath("/usr/share/wayland-protocols/stable/linux-dmabuf/linux-dmabuf-v1.xml") },
    };

    for (hyprwayland_scanner_args) |cmd| {
        const run = b.addRunArtifact(hyprwayland_scanner);
        run.addArgs(cmd.args);
        run.addFileArg2(cmd.path, .{});
        const dir = run.addOutputDirectoryArg2("protocols", .{});
        _ = protocols_wf.addCopyDirectory(dir, "protocols", .{
            .include_extensions = &.{ ".cpp", ".hpp" },
        });
    }

    const protocols_dir = protocols_wf.getDirectory().path(b, "protocols");
    lib.step.dependOn(&protocols_wf.step);

    lib.root_module.addCSourceFiles(.{
        .root = protocols_dir,
        .files = &.{
            "wayland.cpp",
            "xdg-shell.cpp",
            "linux-dmabuf-v1.cpp",
        },
        .language = .cpp,
        .flags = cflags,
    });

    // generate HWDATA
    // may need to open an issue in zig cause like this is to hackish
    const hwdata_string = b.run(&.{
        "sh",
        "-c",
        \\exec "$1" < "$2"
        ,
        "sh",
        upstream.builder.root.joinString(b.allocator, "data/hwdata.sh") catch @panic("OOM"),
        "/usr/share/hwdata/pnp.ids",
    });
    const configure_hwdata = b.addConfigHeader(
        .{
            .style = .{
                .cmake = upstream.path("data/hwdata.hpp.in"),
            },
            .include_path = "hwdata.hpp",
        },
        .{
            .HWDATA_PNP_IDS = hwdata_string,
        },
    );
    lib.root_module.addConfigHeader(configure_hwdata);

    lib.root_module.addIncludePath(configure_hwdata.getOutputDir());
    lib.root_module.addIncludePath(protocols_dir);
    lib.root_module.addIncludePath(upstream.path("src"));
    lib.root_module.addIncludePath(upstream.path("src/include"));
    lib.root_module.addIncludePath(upstream.path("include"));

    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16"));
    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16/x86_64-pc-linux-gnu"));
    lib.root_module.addCMacro("AQUAMARINE_VERSION", version);
    lib.root_module.addCMacro("AQUAMARINE_HAS_LIBINPUT_PLUGINS", "");
    // lib.root_module.addCMacro("HYPRLAND_DEBUG", version);

    const hyprutils = @import("hyprutils.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
        .linkage = options.linkage,
    });
    lib.root_module.linkLibrary(hyprutils);

    for (system_libs) |system_lib| {
        lib.root_module.linkSystemLibrary(system_lib, .{});
    }

    lib.installHeadersDirectory(upstream.path("include/aquamarine"), "aquamarine", .{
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
};

const files: []const []const u8 = &.{
    "src/allocator/Allocator.cpp",
    "src/allocator/DRMDumb.cpp",
    "src/allocator/GBM.cpp",
    "src/allocator/Swapchain.cpp",
    "src/backend/Backend.cpp",
    "src/backend/drm/AsyncCommit.cpp",
    "src/backend/drm/CommitThread.cpp",
    "src/backend/drm/DRM.cpp",
    "src/backend/drm/impl/Atomic.cpp",
    "src/backend/drm/impl/Legacy.cpp",
    "src/backend/drm/Math.cpp",
    "src/backend/drm/Props.cpp",
    "src/backend/drm/Renderer.cpp",
    "src/backend/FrameScheduler.cpp",
    "src/backend/Headless.cpp",
    "src/backend/Logger.cpp",
    "src/backend/Null.cpp",
    "src/backend/Session.cpp",
    "src/backend/Wayland.cpp",
    "src/buffer/Buffer.cpp",
    "src/input/Input.cpp",
    "src/misc/Attachment.cpp",
    "src/output/Output.cpp",
    "src/output/OutputTiming.cpp",
    "src/utils/FormatUtils.cpp",
    "src/utils/Shared.cpp",
};

const system_libs: []const []const u8 = &.{
    "stdc++",
    "drm",
    "pixman-1",
    "seat",
    "wayland-client",
    "gbm",
    "udev",
    "display-info",
    "EGL",
    "GLESv2",
    "pthread",
};
