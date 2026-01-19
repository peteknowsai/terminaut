# Directory Structure

## Root Layout

```
terminaut-ghostty/
├── src/                    # Zig core (libghostty)
├── macos/                  # macOS Swift app
│   └── Sources/
│       ├── App/            # App lifecycle
│       ├── Ghostty/        # Original Ghostty UI
│       └── Terminaut/      # NEW: Terminaut-specific code
├── daemon/                 # Background state daemon
├── config/                 # Configuration scripts
├── scripts/                # Build/version scripts
├── include/                # C API headers
├── zig-out/                # Build output
└── .planning/              # GSD planning docs
```

## Core Directories

### `src/` - Zig Core (libghostty)
Terminal emulator core written in Zig with Metal GPU rendering.
```
src/
├── terminal/           # Terminal state machine
├── renderer/           # Metal rendering
├── font/               # Font loading/shaping
├── input/              # Keyboard/mouse handling
├── config/             # Configuration parsing
└── apprt/              # App runtime abstraction
```

### `macos/Sources/` - Swift App

```
macos/Sources/
├── App/macOS/
│   ├── AppDelegate.swift       # App entry, modified for Terminaut
│   └── main.swift
├── Ghostty/
│   ├── Ghostty.App.swift       # Original app wrapper
│   ├── Ghostty.Config.swift    # Config handling
│   └── ...                     # Terminal views, surfaces
└── Terminaut/                  # ALL NEW TERMINAUT CODE
    ├── TerminautCoordinator.swift    # Main orchestrator
    ├── LauncherView.swift            # Project grid
    ├── ProjectStore.swift            # Project persistence
    ├── SessionState.swift            # WebSocket state client
    ├── TerminautRootView.swift       # Root view wrapper
    ├── TerminautTerminalWrapper.swift # Terminal + dashboard
    └── Panels/                       # Dashboard panels
        ├── StatusPanel.swift
        ├── VitalsPanel.swift
        ├── GitPanel.swift
        ├── TodosPanel.swift
        └── SkillsPanel.swift
```

### `daemon/` - State Daemon

```
daemon/
├── src/
│   ├── index.ts        # WebSocket server entry
│   ├── watcher.ts      # File system watcher
│   ├── enricher.ts     # Git/GitHub/skills enrichment
│   ├── differ.ts       # State diffing
│   └── types.ts        # Shared types
├── package.json
├── tsconfig.json
└── install.sh          # Build & LaunchAgent setup
```

## Key Files

| File | Purpose |
|------|---------|
| `CLAUDE.md` | AI assistant instructions |
| `build.zig` | Main build configuration |
| `scripts/bump-version.sh` | Version incrementer |
| `config/terminaut-sync.sh` | Claude Code statusline hook |
| `macos/Sources/App/macOS/AppDelegate.swift` | App entry (shows launcher) |
| `macos/Sources/Terminaut/TerminautCoordinator.swift` | Central orchestrator |

## Data Directories (Runtime)

```
~/.terminaut/
├── projects.json       # Project list
├── states/             # Per-project state files
│   └── project-{name}.json
├── config.json         # User config (usage key, etc.)
└── watcher.log         # Debug logs

~/.local/bin/
└── terminaut-daemon    # Compiled daemon binary

~/Library/LaunchAgents/
└── com.peteknowsai.terminaut-daemon.plist
```

## Naming Conventions

- **Zig**: snake_case for functions/variables, PascalCase for types
- **Swift**: camelCase for functions/variables, PascalCase for types
- **TypeScript**: camelCase throughout
- **Files**: PascalCase for Swift classes, kebab-case for scripts
