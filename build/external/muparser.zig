const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

// const version = "\"0.8.0\"";
pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("muparser", .{});

    const lib = b.addLibrary(.{
        .name = "muparser",
        .root_module = b.createModule(.{
            .target = options.target,
            .optimize = options.optimize,
            .link_libcpp = false,
        }),
        .linkage = options.linkage,
    });
    @import("../libstdcpp.zig").add(b, lib);
    lib.root_module.addCSourceFiles(.{
        .root = upstream.path(""),
        .files = files,
        .language = .cpp,
        .flags = cflags,
    });

    lib.root_module.addIncludePath(upstream.path("src"));
    lib.root_module.addIncludePath(upstream.path("include"));

    lib.installHeadersDirectory(upstream.path("include"), "muparser", .{
        .include_extensions = &.{ ".h", ".hpp" },
    });

    return lib;
}

const cflags = &.{
    "-std=c++26",
};

const files: []const []const u8 = &.{
    "src/muParser.cpp",
    "src/muParserBase.cpp",
    "src/muParserBytecode.cpp",
    "src/muParserCallback.cpp",
    "src/muParserDLL.cpp",
    "src/muParserError.cpp",
    "src/muParserInt.cpp",
    "src/muParserTokenReader.cpp",
};
