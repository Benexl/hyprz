const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("re2", .{});

    const lib = b.addLibrary(.{
        .name = "re2",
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
        .flags = cflags,
    });

    lib.root_module.addIncludePath(upstream.path(""));
    lib.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include"));

    for (system_libs) |system_lib| {
        lib.root_module.linkSystemLibrary(system_lib, .{});
    }

    for (headers) |h| {
        _ = lib.installHeader(upstream.path(h), h);
    }

    return lib;
}

const cflags: []const []const u8 = &.{"-std=c++26"};

const files: []const []const u8 = &.{
    "re2/bitmap256.cc",
    "re2/bitstate.cc",
    "re2/compile.cc",
    "re2/dfa.cc",
    "re2/filtered_re2.cc",
    "re2/mimics_pcre.cc",
    "re2/nfa.cc",
    "re2/onepass.cc",
    "re2/parse.cc",
    "re2/perl_groups.cc",
    "re2/prefilter.cc",
    "re2/prefilter_tree.cc",
    "re2/prog.cc",
    "re2/re2.cc",
    "re2/regexp.cc",
    "re2/set.cc",
    "re2/simplify.cc",
    "re2/tostring.cc",
    "re2/unicode_casefold.cc",
    "re2/unicode_groups.cc",
    "util/rune.cc",
    "util/strutil.cc",
};

const headers: []const []const u8 = &.{
    "re2/filtered_re2.h",
    "re2/re2.h",
    "re2/set.h",
    "re2/stringpiece.h",
};

const system_libs: []const []const u8 = &.{
    "absl_base",
    "absl_hash",
    "absl_strings",
    "absl_synchronization",
};
