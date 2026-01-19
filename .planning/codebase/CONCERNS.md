# Technical Concerns

## Incomplete Features

### Dashboard Sidebar (High Priority)
**Location**: `macos/Sources/Terminaut/TerminautTerminalWrapper.swift`
**Issue**: Dashboard sidebar not attaching properly to terminal
**Impact**: Core UX feature not working

### Tab Bar for Sessions
**Location**: Needs implementation in `TerminautRootView.swift`
**Issue**: Multiple active sessions can't be switched via tabs
**Impact**: Multi-project workflow broken

### Keyboard Navigation
**Location**: `LauncherView.swift`, `TerminautCoordinator.swift`
**Issue**: Arrow key events not reaching launcher window consistently
**Impact**: Controller-first UX compromised

### Missing Panels
- **Tools panel** - Not created
- **Agents/Background panel** - Not created
**Location**: `macos/Sources/Terminaut/Panels/`

### Controller Input
**Issue**: Game controller handling not implemented
**Impact**: Primary input method not working

### Voice Dictation
**Issue**: Not implemented
**Impact**: Voice-first input goal not met

## Technical Debt

### Binary Naming
**Location**: `zig-out/Terminaut.app/Contents/MacOS/ghostty`
**Issue**: Binary still named `ghostty` instead of `Terminaut`
**Impact**: Confusing, accessibility permission shows wrong name

### Accessibility Permission
**Issue**: Shows "ghostty" instead of "terminaut" in System Preferences
**Cause**: Binary name and possibly Info.plist configuration

### State File Naming
**Location**: `~/.terminaut/states/`
**Issue**: Some legacy state files with UUID names exist alongside `project-{name}.json`
**Impact**: Disk clutter, potential confusion

### Shell Template Literals
**Location**: `daemon/src/enricher.ts` (previously)
**Issue**: Bun's `$\`...\`` syntax fails in compiled binary with special paths
**Status**: Fixed by switching to `Bun.spawn()`

## Performance Concerns

### Daemon Enrichment
**Location**: `daemon/src/enricher.ts`
**Concern**: Git/GitHub operations run sequentially, could be slow for many projects
**Mitigation**: Debouncing (50ms), parallel per-project, but could optimize further

### State File Watching
**Location**: `daemon/src/watcher.ts`
**Concern**: Watches entire `~/.terminaut/states/` directory
**Impact**: Many files = many file descriptors

### SwiftUI Re-renders
**Location**: Various panel views
**Concern**: `@Published` state changes trigger full re-renders
**Mitigation**: Could use more granular state objects

## Security Considerations

### Daemon Port
**Location**: `daemon/src/index.ts`
**Concern**: WebSocket server on `localhost:19876` has no authentication
**Risk**: Low (localhost only), but any local process could connect
**Mitigation**: Could add token-based auth if needed

### State Files
**Location**: `~/.terminaut/states/*.json`
**Concern**: Contain project paths, potentially sensitive
**Risk**: Low (readable only by user)

### Usage API Key
**Location**: `~/.terminaut/config.json`
**Concern**: API key stored in plain text
**Risk**: Medium - could be extracted if machine compromised

## Fragile Areas

### Claude Code Statusline Hook
**Location**: `config/terminaut-sync.sh`
**Fragility**: Depends on Claude Code's JSON output format
**Risk**: Claude Code updates could break parsing

### Git Command Parsing
**Location**: `daemon/src/enricher.ts`
**Fragility**: Parses git command output
**Risk**: Git version differences could cause issues

### WebSocket Reconnection
**Location**: `macos/Sources/Terminaut/SessionState.swift`
**Fragility**: Simple 5-second retry, no exponential backoff
**Risk**: Could hammer daemon during issues

## Recommendations

### Immediate
1. Fix dashboard sidebar attachment
2. Fix binary naming (ghostty → Terminaut)
3. Add tab bar for session switching

### Short-term
1. Implement controller input handling
2. Add missing Tools and Agents panels
3. Add WebSocket authentication

### Long-term
1. Voice dictation integration
2. Comprehensive test suite
3. Auto-update server setup
