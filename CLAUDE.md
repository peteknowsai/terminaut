# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Vision

Terminaut is a Ghostty fork that transforms a MacBook Pro 16" into a dedicated Claude Code appliance with **game controller navigation** and **voice-first input**. The goal: use Claude Code without touching the keyboard.

**Core UX principles:**
- 8-bit game controller as primary navigation (PlayStation-style)
- One-button voice dictation for all text input
- Always-visible control panel replacing Claude Code's hidden/toggle UI
- Fullscreen-only, optimized for MacBook Pro 16"

**Two main screens:**

1. **Launcher** (LauncherView) - fullscreen grid of ALL projects, controller-navigable home screen
2. **Session View** - active Claude Code session with terminal + control panel

**Session layout: 2/3 + 1/3 split**
- Left (2/3): Ghostty terminal + tab bar (tabs = ACTIVE sessions only, not all projects)
- Right (1/3): **Control Panel** - interactive panels navigable with controller:
  1. **Project** - current project, switch projects
  2. **Context** - context % usage, manage context
  3. **Tools** - browse tools, enable/disable with button press
  4. **Todos** - select todos, mark complete, add new
  5. **Git/PRs** - select PR to jump into, view status
  6. **Agents/Background** - start/stop agents, kill tasks, view output

Controller navigates between panels (D-pad up/down) and within panels (D-pad left/right or A/B to act).

**Why wrap Claude Code?** Native Claude Code hides useful info behind toggles (context %, tool list). Terminaut surfaces this in always-visible panels. Also integrates Teleport (CLI ↔ web session switching) into controller-friendly UI.

## Workflow

**After making code changes, always build AND copy to Applications:**
```bash
./scripts/bump-version.sh && zig build -Doptimize=ReleaseFast && rm -rf /Applications/Terminaut.app && cp -R zig-out/Terminaut.app /Applications/ && codesign --force --deep --sign "Terminaut Dev" /Applications/Terminaut.app
```

Don't wait to be asked - build and deploy automatically after code changes. This bumps the build number, installs the latest version, and signs it with the local certificate so Accessibility permissions persist.

**This is Terminaut, not Ghostty.** Always refer to the app as "Terminaut" in code, comments, UI, and documentation. The build output should be `Terminaut.app`, not `Ghostty.app`.

## Versioning

Terminaut has its own versioning system, separate from Ghostty:

- **Version file**: `.terminaut-version` (semantic version, e.g., `1.0.0`)
- **Build file**: `.terminaut-build` (increments each build)
- **Tags**: `terminaut-vX.Y.Z` format (e.g., `terminaut-v1.0.0`)
- **Display**: `v1.0.0 (122)` format

**Scripts:**
- `./scripts/bump-version.sh` - Increment build number, outputs current version
- `./scripts/set-version.sh 1.1.0` - Set new semantic version for releases

**Releasing:**
```bash
./scripts/set-version.sh 1.1.0
git tag -a terminaut-v1.1.0 -m "Release description"
git push origin terminaut-v1.1.0
```

The build system (build.zig.zon) is configured for Terminaut versioning and will reject builds if tags don't match the expected `terminaut-vX.Y.Z` format.

## Build Commands

```bash
# Prerequisites
brew install zig
xcodebuild -downloadComponent MetalToolchain

# Build with version bump - RELEASE mode (creates zig-out/Terminaut.app)
./scripts/bump-version.sh && zig build -Doptimize=ReleaseFast

# Debug build (slow, only for debugging issues)
./scripts/bump-version.sh && zig build

# Run directly (release)
zig build run -Doptimize=ReleaseFast

# Run tests
zig build test
zig build test -Dtest-filter=<filter>

# Format code
zig fmt .              # Zig files
prettier --write .     # Everything else

# Clean
make clean
```

**macOS app notes:**
- Use `zig build`, NOT `xcodebuild` directly
- Requires Xcode 26 and macOS 26 SDK (can build on macOS 15)
- Built app outputs to `zig-out/Terminaut.app`

## Architecture

### Tech Stack
- **Core terminal (libghostty)**: Zig + Metal GPU rendering
- **macOS app shell**: Swift/SwiftUI
- **Terminaut UI**: SwiftUI (new code in `macos/Sources/Terminaut/`)

### Key Directories

```
src/                    # Shared Zig core (libghostty)
include/                # C API headers
macos/
├── Sources/
│   ├── App/macOS/      # Main app (AppDelegate.swift modified for Terminaut)
│   ├── Ghostty/        # Original Ghostty Swift UI
│   └── Terminaut/      # NEW: All Terminaut-specific code
│       ├── TerminautCoordinator.swift  # Main coordinator, keyboard/controller handling
│       ├── LauncherView.swift          # Fullscreen project grid
│       ├── ProjectStore.swift          # Project list (~/.terminaut/projects.json)
│       ├── SessionState.swift          # Reads dashboard state from Claude Code
│       ├── TerminautTerminalWrapper.swift  # Terminal + dashboard layout
│       └── Panels/                     # Dashboard panel components
```

### Data Flow

```
App Launch
    ↓
LauncherView (fullscreen project grid, controller-navigable)
    ↓
User selects project (controller or keyboard)
    ↓
TerminautCoordinator.launchProject()
    ↓
Creates Ghostty terminal with:
  - workingDirectory = project.path
  - command = /Users/pete/.local/bin/claude
    ↓
TerminautTerminalWrapper (2/3 terminal + 1/3 dashboard)
    ↓
Claude Code statusline → terminaut-sync.sh → ~/.terminaut/states/project-{name}.json
    ↓
terminaut-daemon (WebSocket) enriches with git/GitHub/skills
    ↓
SessionStateWatcher receives WebSocket push, updates panels
```

### Terminaut Daemon

To prevent UI freezing during Claude Code activity, heavy state processing is offloaded to a background daemon:

```
┌─────────────────────────────────────────────────────────────┐
│              terminaut-daemon (Bun WebSocket Server)        │
│                                                             │
│  ┌──────────────┐   ┌──────────────┐   ┌────────────────┐  │
│  │ File Watcher │──▶│ State Enricher│──▶│ WS Server      │  │
│  │ + Debounce   │   │ (git/gh/skills)│  │ port 19876     │  │
│  └──────────────┘   └──────────────┘   └────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                             │
                    Push diffs via WebSocket
                             │
                             ▼
┌─────────────────────────────────────────────────────────────┐
│                     Terminaut.app                           │
│  ┌──────────────────┐         ┌─────────────────────────┐  │
│  │ SessionStateWatcher│───────▶│ Control Panel           │  │
│  │ (WS + file fallback)│       │ (minimal re-renders)    │  │
│  └──────────────────┘         └─────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

**Install/manage daemon:**
```bash
# Install (builds and creates LaunchAgent)
cd daemon && ./install.sh

# View logs
tail -f /tmp/terminaut-daemon.log

# Health check
curl http://localhost:19876/health

# Restart
launchctl stop com.peteknowsai.terminaut-daemon
launchctl start com.peteknowsai.terminaut-daemon
```

**Files:**
- `daemon/` - Bun TypeScript WebSocket server
- `~/Library/LaunchAgents/com.peteknowsai.terminaut-daemon.plist` - LaunchAgent
- `~/.local/bin/terminaut-daemon` - Compiled binary

### State File Format

`terminaut-sync.sh` writes basic state to `~/.terminaut/states/project-{name}.json`, which `terminaut-daemon` enriches:

```json
{
  "projectName": "terminaut-ghostty",
  "cwd": "~/Projects/terminaut-ghostty",
  "model": "Claude Opus 4.5",
  "contextPercent": 39,
  "quotaPercent": 6,
  "gitBranch": "main",
  "gitUncommitted": 2,
  "gitAhead": 3,
  "gitBehind": 0,
  "todos": [...],
  "openPRs": [...],
  "skills": [...],
  "context": { "totalInputTokens": 50000, ... }
}
```

## Key Modifications from Ghostty

**AppDelegate.swift** - Shows Terminaut launcher instead of default terminal:
```swift
if TerminalController.all.isEmpty && derivedConfig.initialWindow {
    TerminautCoordinator.shared.showLauncherWindow()
}
```

**TerminautCoordinator** - Central hub for:
- Launcher window management
- Project launch (creates terminal + dashboard wrapper)
- Keyboard/controller event handling
- Session lifecycle (returns to launcher when all sessions close)

## Current Status

**Built:**
- Ghostty fork builds and runs
- LauncherView - fullscreen project grid
- ProjectStore - project management, persists to ~/.terminaut/projects.json
- TerminautCoordinator - launcher/session orchestration
- Project selection launches Claude Code in correct directory
- Basic keyboard navigation in launcher
- Panel components started: StatusPanel, VitalsPanel, GitPanel, TodosPanel

**Needs Work:**
- Dashboard sidebar not attaching properly to terminal (TerminautTerminalWrapper)
- Tab bar for multiple active sessions
- Arrow key events not reaching launcher window consistently
- Cmd+L global shortcut to return to launcher
- Tools panel, Agents/Background panel (not yet created)
- Game controller input handling
- Voice dictation integration
- Accessibility permission shows "ghostty" instead of "terminaut"

## Related Files

- `~/.terminaut/projects.json` - Persisted project list
- `~/.terminaut/states/` - Per-project state files (JSON)
- `config/terminaut-sync.sh` - Lightweight statusline script (writes basic state)
- `daemon/` - terminaut-daemon source (Bun WebSocket server)
- `~/.local/bin/terminaut-daemon` - Compiled daemon binary
- `~/Library/LaunchAgents/com.peteknowsai.terminaut-daemon.plist` - LaunchAgent

## Bundle Identity

- **Bundle ID**: `com.peteknowsai.terminaut`
- **Display Name**: Terminaut
- Designed to coexist with regular Ghostty installation

## GSD (Get Shit Done)

This project uses GSD for structured development.

**Commands:**
- `/gsd:next` — Pick next feature, plan, execute
- `/gsd:roadmap` — Review/update roadmap
- `/gsd:quick` — Fast tasks outside the roadmap
- `/gsd:debug` — Systematic debugging

**State:** `.planning/` (gitignored)
