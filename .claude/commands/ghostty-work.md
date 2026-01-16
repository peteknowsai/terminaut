# Ghostty Development Workflow

You are helping a developer work on the Terminaut fork of Ghostty. Provide practical guidance for building, testing, and adding features.

## Prerequisites

```bash
# Install Zig (if not already installed)
brew install zig

# Ensure Xcode with Metal toolchain
xcodebuild -downloadComponent MetalToolchain
```

**Requirements:**
- Xcode 26+ with macOS 26 SDK
- Can build on macOS 15, but needs Xcode 26 beta

## Build Commands

### Standard Development Build
```bash
# Always bump version then build
./scripts/bump-version.sh && zig build
```

**IMPORTANT**: Always use `zig build`, NOT `xcodebuild` directly. The Zig build system orchestrates both Zig and Swift compilation.

### Build Output
- App bundle: `zig-out/Terminaut.app`
- Run directly: `open zig-out/Terminaut.app`

### Run Without Rebuilding
```bash
zig build run
```

### Debug vs Release
```bash
# Debug (default, faster compile, better for development)
zig build

# Release (optimized, slower compile)
zig build -Doptimize=ReleaseFast
```

### Clean Build
```bash
make clean
# or
rm -rf zig-out zig-cache
```

## Development Workflow

### After Making Code Changes
**Always** run version bump + build to catch errors early:
```bash
./scripts/bump-version.sh && zig build
```

### Version Bumping
- `bump-version.sh` increments the build number
- Shows in UI so you can verify you're running new code
- Current version shows in control panel (bottom right)

## Where to Add Code

### New SwiftUI Views (Terminaut UI)
Location: `macos/Sources/Terminaut/`

```
Terminaut/
├── TerminautCoordinator.swift  # Session/window management
├── TerminautRootView.swift     # Root view, control panel
├── LauncherView.swift          # Project selection grid
├── Panels/                     # Dashboard panel components
│   ├── TodosPanel.swift
│   ├── GitPanel.swift
│   └── PanelStyles.swift       # Shared TUI styling
├── Settings/                   # Settings screens
└── GameControllerManager.swift # Controller input
```

### Modifying Terminal Behavior
- Swift terminal wrapper: `macos/Sources/Ghostty/SurfaceView.swift`
- Configuration: `macos/Sources/Ghostty/Ghostty.Config.swift`

### Adding to Zig Core (Advanced)
Location: `src/`
- Requires understanding Zig and libghostty internals
- Changes here affect all platforms

## Common Tasks

### Add a New Dashboard Panel
1. Create `macos/Sources/Terminaut/Panels/MyPanel.swift`
2. Import state from `SessionState`
3. Add to `ControlPanelView` in `TerminautRootView.swift`

### Modify State Data
1. Update JSON output in `config/terminaut-sync.sh`
2. Add property to `SessionState.swift`
3. Use in panel views

### Add Controller Button Handling
1. Find button mapping in `GameControllerManager.swift`
2. Add handler in `setupExtendedGamepad()` or similar
3. Route action through `TerminautCoordinator`

### Modify Launcher Grid
- Edit `LauncherView.swift`
- Project data comes from `ProjectStore.swift`
- Projects stored in `~/.terminaut/projects.json`

## Testing

### Run Tests
```bash
zig build test
zig build test -Dtest-filter=<filter>
```

### Manual Testing
1. Build: `./scripts/bump-version.sh && zig build`
2. Launch: `open zig-out/Terminaut.app`
3. Check version in control panel matches build number

## Code Style

### Swift/SwiftUI
- Use 17pt monospaced font for TUI aesthetic
- Colors: Use SwiftUI `.green`, `.orange`, `.gray`, etc.
- Keep panels minimal, text-based

### Zig
```bash
zig fmt .  # Auto-format Zig files
```

## Common Issues

### Build Fails with Xcode Errors
- Ensure Xcode 26 beta is installed
- Run `xcode-select -p` to verify correct Xcode
- Try `make clean` then rebuild

### Swift Changes Not Taking Effect
- Clean build: `make clean && zig build`
- Verify version number changed after rebuild

### App Crashes on Launch
- Check Console.app for crash logs
- Look for "Terminaut" in processes
- Try debug build for better error messages

## File Locations

| What | Where |
|------|-------|
| Projects list | `~/.terminaut/projects.json` |
| Session state | `~/.terminaut/states/state-{id}.json` |
| Ghostty config | `~/.config/ghostty/config` |
| Build output | `zig-out/Terminaut.app` |
| Statusline script | `config/terminaut-sync.sh` |
