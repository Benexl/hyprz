# HyprZ

https://github.com/user-attachments/assets/53e1c0cd-535c-4c08-b3d8-fa5f686a2797

An experiment to see if we can get hyprland statically compiling on windows
(hyprwindows :) cause why not.

This started as a way for me to get more familiar with the Zig build system and
what better way to get good at something than using it for something unorthodox.
(and a twitter post that showed a new feature that made gap less look cool, that
is merged borders. Plus remembering what happened last time I built from source.
Though when I was finally done found out it wasn't merged yet dang it. But at
least I achieved my main goal of getting good at using the Zig build system :)

## Goals Include

- [x] Test if my idea is sane with an MVP
- [ ] Making it easier to compile hyprland from source and try out interesting forks / PRs. <!-- rumdl-disable-line line-length -->
- [ ] Automatic nightly CI builds of hyprland and its ecosystem
- [ ] All hyprdeps and subdeps ported to Zig build system so we can get fully hyprstatic binaries <!-- rumdl-disable-line line-length -->
- [ ] Ability for dotfile maintainers to statically package their dotfiles together with hyprland in either an AppImage or tarball with a boot script. <!-- rumdl-disable-line line-length -->
- [ ] Support running on distros with less frequent update cycles like Ubuntu
- [ ] Enable the ability for people to have multiple profiles of hyprland but with different dotfiles <!-- rumdl-disable-line line-length -->
- [ ] Easily test someone's dotfiles without it breaking your own configuration
- [ ] Get hyprland running on windows (WSL supports Wayland; so it should be feasible given that Wayland protocol supports a Wayland compositor running another Wayland compositor) <!-- rumdl-disable-line line-length -->

## What Works

You can build and run hyprland from source and all its dependencies with one command.

## Current Cons

It takes about 16 minutes to compile on my machine. (though hyprland is a big
project but would be nice if we can reduce it, was really annoying as I tried to
figure things out; since everything would be redone from scratch, that is
compiling hyprland itself). My machine (i7 10th gen) isn't that powerful so
your mileage may vary.

Currently builds everything maybe nice to add optionally building some stuff.

We still link GNU libstd++ cause all CPP dependencies need to be compiled with
the same C++ standard library and we haven't ported all dependencies. So my
hands are tired here for now. (As such, may not work on distros with long release
cycles like Ubuntu)

Build Assumes standard Linux paths. (more accurately what worked on my machine :)

## Getting Started

### Required Dependencies

- Zig 0.17.1 compiler (yeah whats this doing here in a pure c++ project I wonder :) <!-- rumdl-disable-line line-length -->
- Sh - running hyprland dev scripts (though plans exist to replace it with a Zig tool as has been done already for shader gen) <!-- rumdl-disable-line line-length -->
- System dependencies I haven't ported yet (check the build scripts grep `linkSystemLibrary`)

### Building

Zig will handle fetching all dependencies, building it in the right order,
generating files and link system dependencies I have yet to handle.

So just run, pray and know it works on my machine lol.

```sh
zig build
```

or if you have just (the projects task runner as well as acts as documentation
on all commands the project supports)

```sh
just build
```

And in case you are stuck a proof that it worked on my machine (also what you
should have after running either commands):

<details> <!-- rumdl-disable-line no-inline-html -->

```txt
zig-out
├── lib
│   ├── libhyprutils.so
│   ├── libhyprgraphics.so
│   ├── libmuparser.so
│   ├── libhyprcursor.so
│   ├── libre2.so
│   ├── libaquamarine.so
│   ├── libharfbuzz.so
│   ├── libhyprtoolkit.so
│   ├── libhyprtoolkit-lua.so
│   └── libhyprwire.so
├── include
│   ├── hyprgraphics
│   │   ├── image
│   │   │   ├── PixelBuffer.hpp
│   │   │   └── Image.hpp
│   │   ├── resource
│   │   │   ├── AsyncResourceGatherer.hpp
│   │   │   └── resources
│   │   │       ├── TextResource.hpp
│   │   │       ├── ImageResource.hpp
│   │   │       ├── AsyncResource.hpp
│   │   │       └── StaticImageResource.hpp
│   │   ├── egl
│   │   │   └── Egl.hpp
│   │   ├── cairo
│   │   │   └── CairoSurface.hpp
│   │   └── color
│   │       └── Color.hpp
│   ├── hyprutils
│   │   ├── state
│   │   │   └── KVStateFile.hpp
│   │   ├── os
│   │   │   ├── FileDescriptor.hpp
│   │   │   ├── ProcLock.hpp
│   │   │   ├── Semaphore.hpp
│   │   │   ├── File.hpp
│   │   │   └── Process.hpp
│   │   ├── path
│   │   │   └── Path.hpp
│   │   ├── macros
│   │   │   └── Enums.hpp
│   │   ├── eventLoop
│   │   │   ├── Timer.hpp
│   │   │   ├── EventMask.hpp
│   │   │   ├── FDSource.hpp
│   │   │   ├── EventLoop.hpp
│   │   │   ├── Executor.hpp
│   │   │   └── PostDispatchHook.hpp
│   │   ├── math
│   │   │   ├── Edges.hpp
│   │   │   ├── Box.hpp
│   │   │   ├── Vector2D.hpp
│   │   │   ├── Misc.hpp
│   │   │   ├── Mat3x3.hpp
│   │   │   └── Region.hpp
│   │   ├── string
│   │   │   ├── Numeric.hpp
│   │   │   ├── VarList2.hpp
│   │   │   ├── UTF8.hpp
│   │   │   ├── ConstVarList.hpp
│   │   │   ├── VarList.hpp
│   │   │   └── String.hpp
│   │   ├── animation
│   │   │   ├── BezierCurve.hpp
│   │   │   ├── AnimationConfig.hpp
│   │   │   ├── AnimatedVariable.hpp
│   │   │   ├── Spring.hpp
│   │   │   └── AnimationManager.hpp
│   │   ├── cli
│   │   │   ├── Logger.hpp
│   │   │   └── ArgumentParser.hpp
│   │   ├── misc
│   │   │   └── HyprAssert.hpp
│   │   ├── i18n
│   │   │   └── I18nEngine.hpp
│   │   ├── signal
│   │   │   ├── Signal.hpp
│   │   │   └── Listener.hpp
│   │   ├── memory
│   │   │   ├── WeakPtr.hpp
│   │   │   ├── SharedPtr.hpp
│   │   │   ├── UniquePtr.hpp
│   │   │   ├── Casts.hpp
│   │   │   ├── Atomic.hpp
│   │   │   └── ImplBase.hpp
│   │   └── utils
│   │       └── ScopeGuard.hpp
│   ├── muparser
│   │   ├── muParserBytecode.h
│   │   ├── muParserBase.h
│   │   ├── muParserCallback.h
│   │   ├── muParserDLL.h
│   │   ├── muParser.h
│   │   ├── muParserDef.h
│   │   ├── muParserTemplateMagic.h
│   │   ├── muParserInt.h
│   │   ├── muParserToken.h
│   │   ├── muParserTokenReader.h
│   │   ├── muParserTest.h
│   │   ├── muParserError.h
│   │   └── muParserFixes.h
│   ├── hyprcursor
│   │   ├── shared.h
│   │   ├── hyprcursor.h
│   │   └── hyprcursor.hpp
│   ├── re2
│   │   ├── filtered_re2.h
│   │   ├── re2.h
│   │   ├── stringpiece.h
│   │   └── set.h
│   ├── aquamarine
│   │   ├── buffer
│   │   │   └── Buffer.hpp
│   │   ├── backend
│   │   │   ├── Wayland.hpp
│   │   │   ├── Null.hpp
│   │   │   ├── FrameScheduler.hpp
│   │   │   ├── Session.hpp
│   │   │   ├── Misc.hpp
│   │   │   ├── DRM.hpp
│   │   │   ├── Headless.hpp
│   │   │   ├── Backend.hpp
│   │   │   └── drm
│   │   │       ├── Atomic.hpp
│   │   │       └── Legacy.hpp
│   │   ├── misc
│   │   │   └── Attachment.hpp
│   │   ├── allocator
│   │   │   ├── GBM.hpp
│   │   │   ├── Swapchain.hpp
│   │   │   ├── DRMDumb.hpp
│   │   │   └── Allocator.hpp
│   │   ├── output
│   │   │   └── Output.hpp
│   │   └── input
│   │       └── Input.hpp
│   ├── harfbuzz
│   │   ├── hb-aat-layout.h
│   │   ├── hb-aat.h
│   │   ├── hb-blob.h
│   │   ├── hb-buffer.h
│   │   ├── hb-cairo.h
│   │   ├── hb-coretext.h
│   │   ├── hb-common.h
│   │   ├── hb-draw.h
│   │   ├── hb-deprecated.h
│   │   ├── hb-directwrite.h
│   │   ├── hb-face.h
│   │   ├── hb-gdi.h
│   │   ├── hb-fontations.h
│   │   ├── hb-font.h
│   │   ├── hb-ft.h
│   │   ├── hb-glib.h
│   │   ├── hb-gobject.h
│   │   ├── hb-gobject-structs.h
│   │   ├── hb-gpu.h
│   │   ├── hb-graphite2.h
│   │   ├── hb-icu.h
│   │   ├── hb-map.h
│   │   ├── hb-ot-fetch.h
│   │   ├── hb-ot-font.h
│   │   ├── hb-ot-color.h
│   │   ├── hb-ot-deprecated.h
│   │   ├── hb-ot-layout.h
│   │   ├── hb-ot-meta.h
│   │   ├── hb-ot-math.h
│   │   ├── hb-ot-name.h
│   │   ├── hb-ot-metrics.h
│   │   ├── hb-ot-shape.h
│   │   ├── hb-ot-var.h
│   │   ├── hb-ot.h
│   │   ├── hb-paint.h
│   │   ├── hb-raster.h
│   │   ├── hb-shape.h
│   │   ├── hb-set.h
│   │   ├── hb-shape-plan.h
│   │   ├── hb-script-list.h
│   │   ├── hb-style.h
│   │   ├── hb-subset-depend.h
│   │   ├── hb-subset-serialize.h
│   │   ├── hb-subset.h
│   │   ├── hb-uniscribe.h
│   │   ├── hb-unicode.h
│   │   ├── hb-version.h
│   │   ├── hb-vector.h
│   │   ├── hb-wasm-api.h
│   │   └── hb.h
│   ├── hyprtoolkit
│   │   ├── palette
│   │   │   ├── Color.hpp
│   │   │   ├── Palette.hpp
│   │   │   └── Gradient.hpp
│   │   ├── element
│   │   │   ├── Button.hpp
│   │   │   ├── Canvas.hpp
│   │   │   ├── Line.hpp
│   │   │   ├── Null.hpp
│   │   │   ├── RadioGroup.hpp
│   │   │   ├── Element.hpp
│   │   │   ├── ScrollArea.hpp
│   │   │   ├── Combobox.hpp
│   │   │   ├── Slider.hpp
│   │   │   ├── Textbox.hpp
│   │   │   ├── Checkbox.hpp
│   │   │   ├── Text.hpp
│   │   │   ├── Rectangle.hpp
│   │   │   ├── Spinbox.hpp
│   │   │   ├── Image.hpp
│   │   │   ├── ProgressBar.hpp
│   │   │   ├── RowLayout.hpp
│   │   │   └── ColumnLayout.hpp
│   │   ├── types
│   │   │   ├── FontTypes.hpp
│   │   │   ├── SizeType.hpp
│   │   │   ├── ImageTypes.hpp
│   │   │   ├── PointerShape.hpp
│   │   │   ├── CornerRadii.hpp
│   │   │   └── LayoutTypes.hpp
│   │   ├── window
│   │   │   ├── EmbeddedSurface.hpp
│   │   │   ├── Window.hpp
│   │   │   └── ContextMenu.hpp
│   │   ├── system
│   │   │   ├── Icons.hpp
│   │   │   └── DesktopMethods.hpp
│   │   └── core
│   │       ├── CoreMacros.hpp
│   │       ├── Timer.hpp
│   │       ├── Animation.hpp
│   │       ├── BackendServices.hpp
│   │       ├── SessionLock.hpp
│   │       ├── Output.hpp
│   │       ├── Input.hpp
│   │       ├── DragAndDrop.hpp
│   │       ├── Screencopy.hpp
│   │       ├── EmbeddedBackend.hpp
│   │       ├── Markup.hpp
│   │       ├── Backend.hpp
│   │       └── LogTypes.hpp
│   ├── hyprtoolkit-lua
│   │   ├── LuaState.hpp
│   │   ├── LuaBindings.hpp
│   │   └── Embedding.hpp
│   └── hyprwire
│       ├── hyprwire.hpp
│       └── core
│           ├── ServerSocket.hpp
│           ├── ClientSocket.hpp
│           ├── implementation
│           │   ├── Spec.hpp
│           │   ├── Object.hpp
│           │   ├── Types.hpp
│           │   ├── ClientImpl.hpp
│           │   └── ServerImpl.hpp
│           └── types
│               └── MessageMagic.hpp
└── bin
    ├── hyprwayland-scanner
    ├── hyprcursor-util
    ├── hyprwire-scanner
    ├── hyprctl
    ├── hyprpm
    ├── start
    └── hyprland
```

</details>

But seriously in case there are issues feel free to open them. However, as of
now I want to focus on the other goals after the next Zig release which brings
in some stuff(like `addConfigHeader` supporting `LazyPath`) that will make
things a whole lot nicer (plus also taking a break). So please refrain from
opening issues or PRs on achieving the stated goals until Zig 0.18.0 and only do
so when the current way doesn't work(can be fixed minimally).
