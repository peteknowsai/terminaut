# Architecture

**Analysis Date:** 2026-01-20

## Pattern Overview

**Overall:** Layered Extension Architecture

Terminaut extends the Ghostty terminal emulator (a Zig/Swift macOS app) with a custom SwiftUI overlay system. The original Ghostty provides GPU-accelerated terminal rendering via libghostty (Zig + Metal), while Terminaut adds a fullscreen launcher, control panel, and game controller input layer on top.

**Key Characteristics:**
- Single fullscreen window containing either Launcher or Session view
- Coordinator pattern for navigation state and session management
- Background daemon (Bun) for heavy data enrichment, connected via WebSocket
- Reactive state flow using Combine publishers
- Multiple session tabs sharing single window

## Layers

**Ghostty Core (libghostty):**
- Purpose: GPU-accelerated terminal rendering and PTY management
- Location: `src/` (Zig), `include/` (C headers)
- Contains: Terminal emulator, Metal rendering, PTY handling
- Used by: Swift UI via GhosttyKit framework

**Terminaut UI (SwiftUI):**
- Purpose: Custom launcher, control panel, and session management
- Location: `macos/Sources/Terminaut/`
- Contains: Views, coordinators, state watchers, controller input
- Depends on: GhosttyKit (terminal surfaces), GameController framework
- Used by: AppDelegate (replaces default Ghostty window creation)

**Terminaut Daemon (Bun):**
- Purpose: Background state enrichment (git, GitHub, skills, GSD)
- Location: `daemon/src/`
- Contains: WebSocket server, file watchers, git/gh CLI integration
- Depends on: Bun runtime, gh CLI, git CLI
- Used by: SessionStateWatcher via WebSocket

**State Sync Layer (Shell):**
- Purpose: Lightweight Claude Code statusline parsing
- Location: `config/terminaut-sync.sh`
- Contains: Bash script run on each Claude Code prompt
- Depends on: jq, curl
- Used by: Claude Code statusLine hook

## Data Flow

**Project Launch Flow:**

1. User selects project in LauncherView (keyboard/controller)
2. `TerminautCoordinator.launchProject()` called
3. Coordinator creates `Ghostty.SurfaceView` with project config
4. SurfaceView spawns terminal with `exec claude -c` command
5. View transitions from Launcher to SessionView
6. SessionStateWatcher connects to daemon WebSocket

**State Synchronization Flow:**

1. Claude Code calls `terminaut-sync.sh` on each prompt (statusLine hook)
2. Script parses JSON input, extracts context/quota/todos
3. Writes minimal state to `~/.terminaut/states/project-{name}.json`
4. Daemon's StateWatcher detects file change
5. Daemon calls `enrichState()` - adds git info, PRs, skills, GSD
6. Daemon broadcasts enriched state via WebSocket
7. SessionStateWatcher receives update, publishes to SwiftUI views
8. Control panel panels re-render with new data

**Controller Input Flow:**

1. GameControllerManager discovers controller via GCController
2. Controller events published to `@Published` properties
3. TerminautCoordinator subscribes via Combine
4. In launcher: D-pad navigates grid, A confirms selection
5. In session: D-pad sends arrow keys, A sends Enter, R2 triggers dictation

**State Management:**
- Coordinator: `showLauncher`, `activeProject`, `activeSessions`, `selectedSessionIndex`
- SessionStateWatcher: Real-time Claude Code state via WebSocket
- ProjectStore: Persisted project list (`~/.terminaut/projects.json`)
- GameControllerManager: Controller connection state, input events

## Key Abstractions

**Session:**
- Purpose: Represents an active Claude Code session with its terminal
- Examples: `TerminautCoordinator.Session` struct
- Pattern: Holds Project reference + Ghostty.SurfaceView

**SessionState:**
- Purpose: Real-time state of a Claude Code session
- Examples: `macos/Sources/Terminaut/SessionState.swift`, `daemon/src/types.ts`
- Pattern: Codable struct matching daemon JSON output

**Project:**
- Purpose: A directory that can be opened in Claude Code
- Examples: `macos/Sources/Terminaut/ProjectStore.swift`
- Pattern: Persisted to JSON, scanned from ~/Projects

## Entry Points

**App Launch:**
- Location: `macos/Sources/App/macOS/AppDelegate.swift`
- Triggers: App startup
- Responsibilities: Creates TerminautCoordinator, calls createMainWindow()

**Coordinator Window Creation:**
- Location: `macos/Sources/Terminaut/TerminautCoordinator.swift` (createMainWindow)
- Triggers: AppDelegate on launch
- Responsibilities: Creates NSWindow with TerminautRootView, enters fullscreen

**Daemon Main:**
- Location: `daemon/src/index.ts`
- Triggers: LaunchAgent on login
- Responsibilities: Starts WebSocket server, file watchers

## Error Handling

**Strategy:** Graceful degradation with fallbacks

**Patterns:**
- WebSocket failure: Falls back to file polling (1s interval)
- Daemon not running: State file still written by terminaut-sync.sh
- Controller disconnect: Keyboard navigation always available
- Accessibility permission denied: Voice dictation disabled, logs warning

## Cross-Cutting Concerns

**Logging:**
- Swift: print() statements with emoji prefixes (e.g., `🎮`, `🔴`)
- Daemon: console.log() with `[Daemon]` prefix
- State watcher: Writes to `~/.terminaut/watcher.log`

**Validation:**
- Project paths checked for existence during scan
- State file JSON validated before parsing
- Controller input has deadzones and debouncing

**Authentication:**
- Accessibility permissions required for controller keyboard simulation
- GitHub PRs fetched only for `peteknowsai` repos (gh CLI auth assumed)

## Component Relationships

```
┌────────────────────────────────────────────────────────────────────────────┐
│                           Terminaut.app                                    │
│  ┌─────────────────────────────────────────────────────────────────────┐  │
│  │                    TerminautRootView                                │  │
│  │  ┌─────────────────────┐    ┌───────────────────────────────────┐  │  │
│  │  │    LauncherView     │    │        TerminautSessionView       │  │  │
│  │  │  (Project Grid)     │    │  ┌───────────┐  ┌──────────────┐  │  │  │
│  │  │                     │    │  │ Terminal  │  │ControlPanel  │  │  │  │
│  │  │   ProjectStore      │    │  │(SurfaceView)│ │(25% width)   │  │  │  │
│  │  └─────────────────────┘    │  └───────────┘  └──────────────┘  │  │  │
│  └─────────────────────────────────────────────────────────────────────┘  │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐  │
│  │                    TerminautCoordinator                             │  │
│  │  - showLauncher, activeProject, activeSessions                      │  │
│  │  - launchProject(), returnToLauncher(), switchToSession()           │  │
│  │  - Controller button → key simulation                               │  │
│  └─────────────────────────────────────────────────────────────────────┘  │
│                                                                            │
│  ┌────────────────────────────┐  ┌──────────────────────────────────────┐ │
│  │  GameControllerManager    │  │      SessionStateWatcher            │ │
│  │  - GCController discovery │  │  - WebSocket to daemon              │ │
│  │  - Button/D-pad events    │  │  - File fallback polling            │ │
│  │  - Trigger/stick handling │  │  - @Published state                 │ │
│  └────────────────────────────┘  └──────────────────────────────────────┘ │
└────────────────────────────────────────────────────────────────────────────┘
                                       │
                                       │ WebSocket (ws://localhost:19876)
                                       ▼
┌────────────────────────────────────────────────────────────────────────────┐
│                         terminaut-daemon (Bun)                             │
│  ┌───────────────┐  ┌───────────────┐  ┌────────────────────────────────┐ │
│  │ StateWatcher  │  │  GSDWatcher   │  │        enricher.ts             │ │
│  │ (file watch)  │  │ (.planning/)  │  │  - getGitInfo() via git CLI    │ │
│  │               │──│               │──│  - getGitHubPRs() via gh CLI   │ │
│  │               │  │               │  │  - scanSkills()                │ │
│  │               │  │               │  │  - getGSDState()               │ │
│  └───────────────┘  └───────────────┘  └────────────────────────────────┘ │
└────────────────────────────────────────────────────────────────────────────┘
                                       ▲
                                       │ File writes
                                       │
┌────────────────────────────────────────────────────────────────────────────┐
│                      terminaut-sync.sh                                     │
│  - Runs on Claude Code statusLine hook                                     │
│  - Parses JSON from Claude Code                                            │
│  - Writes ~/.terminaut/states/project-{name}.json                          │
└────────────────────────────────────────────────────────────────────────────┘
```

## File Dependencies

**Coordinator Dependencies:**
- `macos/Sources/Terminaut/TerminautCoordinator.swift` → GameControllerManager, ProjectStore
- Creates: Ghostty.SurfaceView instances

**Session View Dependencies:**
- `macos/Sources/Terminaut/TerminautRootView.swift` → TerminautCoordinator, SessionStateWatcher
- Uses: GhosttyKit.SurfaceWrapper

**Daemon Dependencies:**
- `daemon/src/index.ts` → watcher.ts, gsd-watcher.ts, enricher.ts, differ.ts
- Calls: git CLI, gh CLI

---

*Architecture analysis: 2026-01-20*
