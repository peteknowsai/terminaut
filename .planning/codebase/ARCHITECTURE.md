# Architecture

## System Overview

Terminaut is a Ghostty fork that wraps Claude Code in a dedicated appliance experience.

```
┌─────────────────────────────────────────────────────────────────┐
│                      Terminaut.app (Swift)                      │
│  ┌──────────────────┐  ┌─────────────────────────────────────┐  │
│  │   LauncherView   │  │         Session View                │  │
│  │   (project grid) │  │  ┌────────────┬──────────────────┐  │  │
│  │                  │  │  │  Terminal  │  Control Panel   │  │  │
│  │  [Project 1]     │  │  │  (Ghostty) │  - Status        │  │  │
│  │  [Project 2]     │──▶│  │            │  - Git           │  │  │
│  │  [Project 3]     │  │  │  claude    │  - Todos         │  │  │
│  │  ...             │  │  │            │  - Skills        │  │  │
│  └──────────────────┘  │  └────────────┴──────────────────┘  │  │
└─────────────────────────────────────────────────────────────────┘
           │                              │
           │                              │ WebSocket
           ▼                              ▼
┌──────────────────────┐    ┌──────────────────────────────────┐
│ ~/.terminaut/        │    │     terminaut-daemon (Bun)       │
│   projects.json      │    │                                  │
│   states/*.json ◀────┼────│  File Watcher → Enricher → WS   │
└──────────────────────┘    │                                  │
                            │  Adds: git info, PRs, skills     │
                            └──────────────────────────────────┘
```

## Layer Architecture

### Layer 1: Zig Core (libghostty)
- Terminal state machine and VT parser
- Metal GPU rendering pipeline
- Font loading and text shaping
- Input handling (keyboard, mouse)
- **Entry**: `src/main.zig`, compiled as library

### Layer 2: Swift App Shell
- Window management (AppKit)
- SwiftUI views for Terminaut UI
- Ghostty surface hosting
- **Entry**: `macos/Sources/App/macOS/AppDelegate.swift`

### Layer 3: Terminaut Coordinator
- Orchestrates launcher ↔ session transitions
- Manages project state
- Handles keyboard/controller input
- **Entry**: `macos/Sources/Terminaut/TerminautCoordinator.swift`

### Layer 4: Background Daemon
- Watches state files for changes
- Enriches with git/GitHub/skills data
- Pushes updates via WebSocket
- **Entry**: `daemon/src/index.ts`

## Data Flow

```
1. App Launch
   └── AppDelegate shows LauncherView

2. User selects project
   └── TerminautCoordinator.launchProject()
       └── Creates TerminalController with:
           - workingDirectory = project.path
           - command = claude

3. Claude Code runs in terminal
   └── Statusline hook triggers terminaut-sync.sh
       └── Writes basic state to ~/.terminaut/states/project-{name}.json

4. Daemon enriches state
   └── Watches state files
       └── Adds git info, PRs, skills
           └── Writes enriched state back to file
               └── Broadcasts diff via WebSocket

5. App receives update
   └── SessionStateWatcher (WebSocket client)
       └── Updates @Published state
           └── SwiftUI re-renders affected panels
```

## Key Patterns

### State Management
- **Daemon handles heavy work** - git, GitHub API, skill scanning
- **WebSocket push** - No polling on main thread
- **Diff-based updates** - Only changed fields transmitted
- **File fallback** - Works even if daemon not running

### View Coordination
- `TerminautCoordinator` is singleton orchestrator
- `@StateObject` for view-local state
- `@ObservedObject` for shared state (SessionStateWatcher)
- Combine for reactive updates

### Build Integration
- Zig builds both core and Xcode project
- Swift compiled via xcodebuild (invoked by Zig)
- Daemon built separately with Bun

## Entry Points

| Component | Entry Point |
|-----------|-------------|
| macOS App | `macos/Sources/App/macOS/main.swift` |
| App Logic | `macos/Sources/App/macOS/AppDelegate.swift` |
| Terminaut | `macos/Sources/Terminaut/TerminautCoordinator.swift` |
| Daemon | `daemon/src/index.ts` |
| Statusline | `config/terminaut-sync.sh` |
