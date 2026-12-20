const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.graph.host;
    const optimize = b.standardOptimizeOption(.{});

    const hyprwayland_scanner = @import("build/hyprwayland-scanner.zig").addExecutable(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprwayland_scanner);

    const hyprutils = @import("build/hyprutils.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprutils);

    const hyprgraphics = @import("build/hyprgraphics.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprgraphics);

    const hyprlang = @import("build/hyprlang.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprlang);

    const hyprcursor = @import("build/hyprcursor.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprcursor);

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

    const hyprtoolkit = @import("build/hyprtoolkit.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprtoolkit);

    const hyprtoolkit_lua = @import("build/hyprtoolkit-lua.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprtoolkit_lua);

    const hyprwire = @import("build/hyprwire.zig").addLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprwire);

    const hyprwire_scanner = @import("build/hyprwire.zig").addExecutable(b, .{
        .target = target,
        .optimize = optimize,
    });
    b.installArtifact(hyprwire_scanner);
}
