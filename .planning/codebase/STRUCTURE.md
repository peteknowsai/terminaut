# Codebase Structure

**Analysis Date:** 2026-01-20

## Directory Layout

```
terminaut-ghostty/
├── macos/                          # macOS app (Swift/SwiftUI)
│   └── Sources/
│       ├── App/macOS/              # Modified Ghostty app entry point
│       ├── Ghostty/                # Original Ghostty Swift UI
│       └── Terminaut/              # NEW: All Terminaut-specific code
│           ├── Panels/             # Control panel components
│           ├── FlipScreen/         # L2 overlay panes
│           └── Settings/           # Settings views
├── daemon/                         # Background state daemon (Bun)
│   └── src/                        # TypeScript source
├── src/                            # Ghostty core (Zig)
├── include/                        # C API headers
├── config/                         # Config files and scripts
│   └── terminaut-sync.sh           # Claude Code statusline hook
├── scripts/                        # Build/version scripts
├── .terminaut-version              # Semantic version (e.g., 1.0.0)
└── .terminaut-build                # Build number (auto-incremented)
```

## Directory Purposes

**macos/Sources/Terminaut/:**
- Purpose: All Terminaut-specific SwiftUI code
- Contains: Views, coordinators, state management, controller input
- Key files:
  - `TerminautCoordinator.swift` - Central state/navigation manager
  - `TerminautRootView.swift` - Root view switching launcher/session
  - `LauncherView.swift` - Fullscreen project grid
  - `SessionState.swift` - Claude Code session state model
  - `GameControllerManager.swift` - Controller input handling
  - `ProjectStore.swift` - Project list persistence

**macos/Sources/Terminaut/Panels/:**
- Purpose: Control panel UI components (right 25% of session view)
- Contains: Individual panel views for different data sections
- Key files:
  - `GitDetailsPanel.swift` - Branch, uncommitted, ahead/behind
  - `GitPanel.swift` - Open PRs list
  - `GSDRoadmapPanel.swift` - Feature roadmap display
  - `GSDCurrentFeaturePanel.swift` - Current feature steps
  - `GSDSessionsPanel.swift` - Debug/quick task display
  - `VitalsPanel.swift` - Context/quota bars
  - `PanelStyles.swift` - TUI-style shared utilities

**macos/Sources/Terminaut/FlipScreen/:**
- Purpose: L2-triggered fullscreen overlay panes
- Contains: Detailed views shown when holding L2 trigger
- Key files:
  - `FlipScreenView.swift` - Container with tabbed panes
  - `GSDPane.swift` - GSD roadmap/feature details
  - `SkillsPane.swift` - Available commands/skills
  - `AgentsPane.swift` - Background agents list
  - `CommandsPane.swift` - Used commands history

**macos/Sources/Terminaut/Settings/:**
- Purpose: Settings UI (Start button or Cmd+,)
- Contains: Configuration views
- Key files:
  - `TerminautSettingsView.swift` - Main settings container
  - `ControllerSettingsView.swift` - Controller configuration

**daemon/src/:**
- Purpose: Background daemon for state enrichment
- Contains: WebSocket server, file watchers, enrichment logic
- Key files:
  - `index.ts` - Main entry point, WebSocket server
  - `watcher.ts` - File system watcher for state files
  - `gsd-watcher.ts` - Watches .planning/ directories
  - `enricher.ts` - Adds git/GitHub/skills data
  - `differ.ts` - Computes state diffs
  - `types.ts` - Shared TypeScript types

**config/:**
- Purpose: Configuration and hook scripts
- Contains: Claude Code integration script
- Key files:
  - `terminaut-sync.sh` - Statusline hook for Claude Code

**scripts/:**
- Purpose: Build and release tooling
- Contains: Version management scripts
- Key files:
  - `bump-version.sh` - Increments build number
  - `set-version.sh` - Sets semantic version

## Key File Locations

**Entry Points:**
- `macos/Sources/App/macOS/AppDelegate.swift`: App startup, creates coordinator
- `daemon/src/index.ts`: Daemon main, WebSocket server

**Configuration:**
- `.terminaut-version`: Semantic version (e.g., `1.0.0`)
- `.terminaut-build`: Build number (auto-incremented)
- `config/terminaut-sync.sh`: Claude Code statusline hook
- `daemon/install.sh`: Daemon installation script

**Core Logic:**
- `macos/Sources/Terminaut/TerminautCoordinator.swift`: Navigation, sessions, controller
- `macos/Sources/Terminaut/SessionState.swift`: Session data model + WebSocket watcher
- `daemon/src/enricher.ts`: State enrichment (git, PRs, skills, GSD)

**Testing:**
- Not present in Terminaut code (relies on Ghostty's test suite)

## Naming Conventions

**Files:**
- Swift views: `{Name}View.swift` (e.g., `LauncherView.swift`)
- Swift panels: `{Name}Panel.swift` (e.g., `GitPanel.swift`)
- Swift managers: `{Name}Manager.swift` (e.g., `GameControllerManager.swift`)
- Swift stores: `{Name}Store.swift` (e.g., `ProjectStore.swift`)
- TypeScript: `kebab-case.ts` (e.g., `gsd-watcher.ts`)

**Directories:**
- Swift subdirs: PascalCase (e.g., `Panels/`, `FlipScreen/`)
- TypeScript: lowercase (e.g., `src/`)

## Where to Add New Code

**New Control Panel Section:**
- Create: `macos/Sources/Terminaut/Panels/{Name}Panel.swift`
- Add to: `ControlPanelView` in `TerminautRootView.swift`
- State: Add fields to `SessionState.swift` and `daemon/src/types.ts`

**New FlipScreen Pane:**
- Create: `macos/Sources/Terminaut/FlipScreen/{Name}Pane.swift`
- Add to: `FlipScreenView.swift` pane list

**New Daemon Enrichment:**
- Add function in: `daemon/src/enricher.ts`
- Call from: `enrichState()` in same file
- Add types: `daemon/src/types.ts`

**New State Data:**
- Swift model: `macos/Sources/Terminaut/SessionState.swift` (add struct/field)
- TypeScript: `daemon/src/types.ts` (add interface/field)
- Write in: `config/terminaut-sync.sh` or `daemon/src/enricher.ts`

**New Controller Action:**
- Handle in: `macos/Sources/Terminaut/TerminautCoordinator.swift` (handleControllerButton)
- Or view-specific: Subscribe to GameControllerManager publishers

## Special Directories

**~/.terminaut/:**
- Purpose: Runtime data directory
- Generated: Yes (created by app and scripts)
- Committed: No (user-specific data)
- Contents:
  - `projects.json` - Persisted project list
  - `states/` - Per-project state files
  - `config.json` - User config (usage key)
  - `watcher.log` - Debug log

**zig-out/:**
- Purpose: Build output directory
- Generated: Yes (by zig build)
- Committed: No
- Contains: `Terminaut.app` bundle

**daemon/node_modules/:**
- Purpose: Bun dependencies
- Generated: Yes (by bun install)
- Committed: No

---

*Structure analysis: 2026-01-20*
