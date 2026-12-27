build:
    zig build

build-release:
    zig build -Doptimize=ReleaseFast

build-small:
    zig build -Doptimize=ReleaseSmall

build-safe:
    zig build -Doptimize=ReleaseSafe

clean:
    rm -rf ./zig-out
    rm -rf ./zig-pkg
    rm -rf ./.zig-cache
