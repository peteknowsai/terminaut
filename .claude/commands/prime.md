# Prime Context for Terminaut

You are starting work on Terminaut, a Ghostty fork that transforms a MacBook Pro 16" into a dedicated Claude Code appliance with game controller navigation and voice-first input.

## Initial Context Loading

Read these files to understand the project:

1. **Project overview**: Read `CLAUDE.md` for vision, architecture, and current status
2. **Main coordinator**: Read `macos/Sources/Terminaut/TerminautCoordinator.swift`
3. **Launcher view**: Read `macos/Sources/Terminaut/LauncherView.swift`
4. **Session state**: Read `macos/Sources/Terminaut/SessionState.swift`
5. **Control panel**: Read `macos/Sources/Terminaut/TerminautRootView.swift`

## Git Context

Run these commands to understand recent work:

1. **Current state**: `git status` - see uncommitted changes and current branch
2. **Recent commits**: `git log --oneline -20` - understand what's been built recently
3. **Recent changes**: `git diff --stat HEAD~5` - see which files changed in last 5 commits

## Quick Reference

**Build command**: `./scripts/bump-version.sh && zig build`

**Key directories**:
- `macos/Sources/Terminaut/` - All Terminaut-specific SwiftUI code
- `macos/Sources/Ghostty/` - Original Ghostty Swift UI
- `src/` - Shared Zig core (libghostty)

**Two main screens**:
1. LauncherView - fullscreen project grid
2. Session View - terminal (2/3) + control panel (1/3)

## After Reading

Summarize:
- What you understand about the current architecture
- What's working vs needs work (from CLAUDE.md status section)
- Any questions about the codebase

$ARGUMENTS
