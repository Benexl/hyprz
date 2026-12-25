const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    linkage: std.lang.LinkMode = .dynamic,
};

const version = "\"0.3.1\"";
pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprwire", .{});

    const lib = b.addLibrary(.{
        .name = "hyprwire",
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
    lib.root_module.addCMacro("HYPRWIRE_VERSION", version);
    // lib.root_module.addCMacro("HYPRLAND_DEBUG", version);

    const hyprutils = @import("hyprutils.zig").addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
    });
    lib.root_module.linkLibrary(hyprutils);

    for (system_libs) |system_lib| {
        lib.root_module.linkSystemLibrary(system_lib, .{});
    }

    lib.installHeadersDirectory(upstream.path("include/hyprwire"), "hyprwire", .{
        .include_extensions = &.{ ".h", ".hpp" },
    });

    return lib;
}

pub fn addExecutable(b: *std.Build, options: Options) *std.Build.Step.Compile {
    const upstream = b.dependency("hyprwire", .{});

    const exe = b.addExecutable(.{
        .name = "hyprwire-scanner",
        .root_module = b.createModule(.{
            .target = options.target,
            .optimize = options.optimize,
            .link_libcpp = false,
        }),
    });

    exe.root_module.addCSourceFile(.{
        .file = upstream.path("scanner/main.cpp"),
        .language = .cpp,
        .flags = cflags,
    });

    exe.root_module.addIncludePath(upstream.path("include"));

    exe.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16"));
    exe.root_module.addSystemIncludePath(b.graph.cwdRelativePath("/usr/include/c++/16/x86_64-pc-linux-gnu"));
    exe.root_module.addCMacro("SCANNER_VERSION", version);
    // lib.root_module.addCMacro("HYPRLAND_DEBUG", version);

    const lib = addLibrary(b, .{
        .target = options.target,
        .optimize = options.optimize,
    });
    lib.root_module.linkLibrary(lib);

    exe.root_module.linkSystemLibrary("pugixml", .{});

    return exe;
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
    "src/core/client/ClientObject.cpp",
    "src/core/client/ClientSocket.cpp",
    "src/core/implementation/Object.cpp",
    "src/core/implementation/Spec.cpp",
    "src/core/message/MessageBuffer.cpp",
    "src/core/message/MessageFramer.cpp",
    "src/core/message/MessageMagic.cpp",
    "src/core/message/MessageParser.cpp",
    "src/core/message/messages/BindProtocol.cpp",
    "src/core/message/messages/FatalProtocolError.cpp",
    "src/core/message/messages/GenericProtocolMessage.cpp",
    "src/core/message/messages/HandshakeAck.cpp",
    "src/core/message/messages/HandshakeBegin.cpp",
    "src/core/message/messages/HandshakeProtocols.cpp",
    "src/core/message/messages/Hello.cpp",
    "src/core/message/messages/IMessage.cpp",
    "src/core/message/messages/NewObject.cpp",
    "src/core/message/messages/RoundtripDone.cpp",
    "src/core/message/messages/RoundtripRequest.cpp",
    "src/core/server/ServerClient.cpp",
    "src/core/server/ServerObject.cpp",
    "src/core/server/ServerSocket.cpp",
    "src/core/socket/OutgoingQueue.cpp",
    "src/core/socket/SocketHelpers.cpp",
    "src/core/wireObject/IWireObject.cpp",
    "src/helpers/Env.cpp",
    "src/helpers/FFI.cpp",
    "src/helpers/Syscalls.cpp",
};

const system_libs: []const []const u8 = &.{
    "stdc++",
    "ffi",
};
