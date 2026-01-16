# Ghostty Architecture Guide

You are helping a developer understand the Ghostty terminal emulator codebase, specifically the Terminaut fork.

## Overview

Ghostty is a fast, feature-rich terminal emulator. Terminaut is a fork that transforms it into a dedicated Claude Code appliance with game controller navigation.

## Tech Stack

### Core Terminal (libghostty) - Zig
- **Location**: `src/` directory
- **Language**: Zig
- **Purpose**: All terminal emulation logic, parsing, rendering pipeline
- **GPU Rendering**: Metal (macOS), OpenGL/Vulkan (other platforms)
- **Why Zig**: Memory safety without garbage collection, C interop, comptime metaprogramming

### macOS App Shell - Swift/SwiftUI
- **Location**: `macos/Sources/`
- **Language**: Swift with SwiftUI
- **Purpose**: Native macOS app wrapper around libghostty
- **Key Components**:
  - `App/macOS/` - Main app (AppDelegate, window management)
  - `Ghostty/` - Original Ghostty Swift UI components
  - `Terminaut/` - Terminaut-specific additions (launcher, panels, controller support)

### C API Bridge
- **Location**: `include/` directory
- **Purpose**: C headers that expose libghostty to Swift
- **Pattern**: Zig code exports C-compatible functions, Swift calls via bridging header

## Directory Structure

```
terminaut-ghostty/
├── src/                    # Zig core (libghostty)
│   ├── terminal/           # Terminal emulation
│   ├── font/               # Font handling
│   └── renderer/           # Metal/GPU rendering
├── include/                # C API headers for Swift bridging
├── macos/
│   ├── Sources/
│   │   ├── App/macOS/      # AppDelegate, main entry
│   │   ├── Ghostty/        # Original Ghostty SwiftUI
│   │   │   ├── SurfaceView.swift    # Terminal surface
│   │   │   └── ...
│   │   └── Terminaut/      # Fork-specific code
│   │       ├── TerminautCoordinator.swift  # Main coordinator
│   │       ├── LauncherView.swift          # Project grid
│   │       ├── Panels/                     # Dashboard panels
│   │       └── GameControllerManager.swift # Controller input
│   └── Ghostty.xcodeproj/  # Xcode project (used by zig build)
├── build.zig               # Zig build system
└── scripts/
    └── bump-version.sh     # Version management
```

## Data Flow

```
User Input (keyboard/controller)
         ↓
    SwiftUI Views (Terminaut/)
         ↓
    Ghostty.SurfaceView
         ↓
    libghostty (Zig) via C API
         ↓
    Terminal State + Render Commands
         ↓
    Metal GPU Rendering
         ↓
    Screen
```

## Key Concepts

### Surface
A "surface" is Ghostty's abstraction for a terminal instance. Each tab/split has its own surface.
- `Ghostty.SurfaceView` - SwiftUI wrapper
- Contains PTY, terminal state, renderer

### Terminal Configuration
- Config loaded from `~/.config/ghostty/config`
- Can be overridden programmatically via `SurfaceConfiguration`
- Terminaut sets custom config (working directory, initial command)

### The Zig Build System
- `build.zig` orchestrates everything
- Compiles Zig → libghostty static library
- Invokes xcodebuild for Swift compilation
- Links everything into final .app bundle

## Terminaut-Specific Architecture

### TerminautCoordinator
Central hub managing:
- Window state (launcher vs session)
- Active sessions/tabs
- Keyboard and controller input routing
- Project launching

### Session State
- Claude Code writes state to `~/.terminaut/states/state-{window_id}.json`
- `SessionStateWatcher` monitors these files
- Dashboard panels read and display the state

### Control Panel (Right 25%)
Always-visible panels showing:
- Context window usage
- Weekly quota
- Todos from Claude Code
- Open PRs
- Background tasks

## When You Need to Understand More

- **Terminal rendering**: Look in `src/renderer/`
- **Input handling**: `src/input/` and `macos/Sources/Ghostty/Input/`
- **Configuration**: `src/config/`
- **Swift-Zig bridge**: `include/ghostty.h` and `macos/Sources/Ghostty/Ghostty.swift`
