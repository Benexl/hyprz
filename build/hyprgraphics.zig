const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

const version = "\"0.8.0\"";
pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprgraphics", .{});

    const lib = b.addLibrary(.{
        .name = "hyprgraphics",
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
        .flags = &.{
            "-std=c++26",
            "-Wall",
            "-Wextra",
            "-Wpedantic",
            "-Wno-unused-parameter",
            "-Wno-unused-value",
            "-Wno-missing-field-initializers",
            "-Wno-missing-braces",
        },
    });

    lib.root_module.addIncludePath(upstream.path("src"));
    lib.root_module.addIncludePath(upstream.path("include"));

    lib.root_module.addCMacro("HYPRGRAPHICS_VERSION", version);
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

    lib.installHeadersDirectory(upstream.path("include/hyprgraphics"), "hyprgraphics", .{});

    return lib;
}

const files: []const []const u8 = &.{
    "src/cairo/CairoSurface.cpp",
    "src/color/Color.cpp",
    "src/egl/Egl.cpp",
    "src/image/formats/Avif.cpp",
    "src/image/formats/Bmp.cpp",
    "src/image/formats/Gif.cpp",
    "src/image/formats/Jpeg.cpp",
    "src/image/formats/JpegXL.cpp",
    "src/image/formats/Png.cpp",
    "src/image/formats/Svg.cpp",
    "src/image/formats/Webp.cpp",
    "src/image/Image.cpp",
    "src/image/PixelBuffer.cpp",
    "src/image/utils/Format.cpp",
    "src/image/utils/Pixels.cpp",
    "src/resource/AsyncResourceGatherer.cpp",
    "src/resource/resources/AsyncResource.cpp",
    "src/resource/resources/ImageResource.cpp",
    "src/resource/resources/StaticImageResource.cpp",
    "src/resource/resources/TextResource.cpp",
};

const system_libs: []const []const u8 = &.{
    "drm",
    "pixman-1",
    "cairo",
    "pangocairo-1.0",
    "jpeg",
    "webp",
    "webpdemux",
    "magic",
    "png",
    "rsvg-2",
    "gif",
    "GLESv2",
    "jxl",
    "heif",
};

const private_headers: []const []const u8 = &.{
    "src/helpers/Memory.hpp",
    "src/image/formats/Avif.hpp",
    "src/image/formats/Bmp.hpp",
    "src/image/formats/Gif.hpp",
    "src/image/formats/Jpeg.hpp",
    "src/image/formats/JpegXL.hpp",
    "src/image/formats/Png.hpp",
    "src/image/formats/Svg.hpp",
    "src/image/formats/Webp.hpp",
    "src/image/utils/AnimationDecoder.hpp",
    "src/image/utils/EncodeSink.hpp",
    "src/image/utils/Format.hpp",
    "src/image/utils/Pixels.hpp",
    "src/resource/resources/AsyncResource.hpp",
};

const public_headers: []const []const u8 = &.{
    "include/hyprgraphics/cairo/CairoSurface.hpp",
    "include/hyprgraphics/color/Color.hpp",
    "include/hyprgraphics/egl/Egl.hpp",
    "include/hyprgraphics/image/Image.hpp",
    "include/hyprgraphics/resource/AsyncResourceGatherer.hpp",
    "include/hyprgraphics/resource/resources/AsyncResource.hpp",
    "include/hyprgraphics/resource/resources/ImageResource.hpp",
    "include/hyprgraphics/resource/resources/StaticImageResource.hpp",
    "include/hyprgraphics/resource/resources/TextResource.hpp",
};
