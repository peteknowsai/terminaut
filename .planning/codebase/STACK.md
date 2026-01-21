# Technology Stack

**Analysis Date:** 2026-01-20

## Languages

**Primary:**
- **Zig** 0.15.2 - Core terminal emulator (libghostty), VT parser, GPU rendering
- **Swift** - macOS app shell, SwiftUI views, AppKit integration
- **TypeScript** - Terminaut daemon (background state enrichment service)

**Secondary:**
- **Shell (Bash)** - Build scripts, statusline sync script (`config/terminaut-sync.sh`)
- **Metal Shading Language** - GPU shaders for terminal rendering

## Runtime

**Environment:**
- Zig 0.15.2+ (minimum required, verified in `build.zig.zon`)
- macOS 26 SDK / Xcode 26 (can build on macOS 15)
- Bun 1.3+ (daemon runtime)

**Package Managers:**
- Zig build system - manages Zig dependencies via `build.zig.zon`
- npm/Bun - manages TypeScript daemon dependencies
- No lockfile for daemon (zero runtime dependencies)

## Frameworks

**Core:**
- **libghostty** - Custom Zig terminal emulator library (from Ghostty)
- **SwiftUI** - macOS UI framework for Terminaut panels and launcher
- **AppKit** - Native macOS windowing and system integration

**Graphics:**
- **Metal** - GPU-accelerated terminal rendering
- **CoreGraphics** - 2D graphics primitives

**Testing:**
- Zig built-in test framework (`zig build test`)
- No external test dependencies

**Build/Dev:**
- **Zig Build System** - Primary build orchestration
- **Xcode/xcodebuild** - Builds Swift portions, invoked by Zig build
- **Bun** - TypeScript compilation and daemon bundling

## Key Dependencies

**Zig Dependencies (from `build.zig.zon`):**

*Critical:*
- `libxev` - Cross-platform event loop (mitchellh/libxev)
- `vaxis` - Terminal UI library (rockorager/libvaxis)
- `z2d` - 2D graphics (vancluever/z2d)
- `zig_objc` - Objective-C interop for macOS (mitchellh/zig-objc)

*Font/Text:*
- `freetype` - Font rendering (`pkg/freetype`)
- `harfbuzz` - Text shaping (`pkg/harfbuzz`)
- `fontconfig` - Font discovery (`pkg/fontconfig`)

*Graphics/Shaders:*
- `glslang` - GLSL to SPIR-V compiler (`pkg/glslang`)
- `spirv_cross` - SPIR-V to Metal shader translation (`pkg/spirv-cross`)

*Utilities:*
- `oniguruma` - Regex engine (`pkg/oniguruma`)
- `zlib` - Compression (`pkg/zlib`)
- `libpng` - PNG support (`pkg/libpng`)
- `simdutf` - Fast UTF encoding (`pkg/simdutf`)
- `wuffs` - Safe image decoding (`pkg/wuffs`)

*Bundled Fonts:*
- JetBrains Mono 2.304
- Nerd Fonts Symbols Only 3.4.0

**TypeScript Dependencies (daemon):**
- `@types/bun` - Bun type definitions (dev only)
- Zero runtime dependencies - uses Bun built-ins

## Configuration

**Environment:**
- `GHOSTTY_RESOURCES_DIR` - Override resources location
- `HOME` - Used for `~/.terminaut/` state directory

**Build Configuration:**
- `build.zig.zon` - Zig package manifest and version
- `.terminaut-version` - Semantic version (1.0.0)
- `.terminaut-build` - Auto-incrementing build number (133)
- `macos/Ghostty.xcodeproj/project.pbxproj` - Xcode project config

**Runtime Configuration:**
- `~/.terminaut/projects.json` - Project list
- `~/.terminaut/states/project-{name}.json` - Per-project state

## Build System

**Primary Build Command:**
```bash
./scripts/bump-version.sh && zig build -Doptimize=ReleaseFast
```

**Build Steps:**
1. `bump-version.sh` increments build number in `.terminaut-build` and `project.pbxproj`
2. `zig build` compiles libghostty (Zig core)
3. Zig invokes xcodebuild for Swift portions
4. Output: `zig-out/Terminaut.app`

**Build Modes:**
- `-Doptimize=ReleaseFast` - Production build (recommended)
- Default (no flag) - Debug build (slow)

**Daemon Build:**
```bash
cd daemon && bun build --compile --outfile ~/.local/bin/terminaut-daemon src/index.ts
```

## Platform Requirements

**Development:**
- macOS 15+ (Sequoia)
- Xcode 26 with macOS 26 SDK
- Zig 0.15.2+
- Bun 1.3+ (for daemon)

**Production:**
- macOS 15+ (targets MacBook Pro 16")
- Code signing: `Terminaut Dev` local certificate
- Accessibility permissions required for input handling

**Install Location:**
- `/Applications/Terminaut.app` - Main application
- `~/.local/bin/terminaut-daemon` - Background daemon
- `~/Library/LaunchAgents/com.peteknowsai.terminaut-daemon.plist` - Daemon LaunchAgent

---

*Stack analysis: 2026-01-20*
