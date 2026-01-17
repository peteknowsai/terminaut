# Prime Terminaut Context

This skill primes the conversation with essential context about the Terminaut project.

## Instructions

Read the following files to understand the current state of the project:

1. **CLAUDE.md** - Project vision, architecture, and current status
2. **Key Swift files** to understand the current implementation:
   - `macos/Sources/Terminaut/TerminautCoordinator.swift` - Main coordinator
   - `macos/Sources/Terminaut/LauncherView.swift` - Project launcher grid
   - `macos/Sources/Terminaut/SessionState.swift` - Dashboard state reading
   - `macos/Sources/Terminaut/TerminautTerminalWrapper.swift` - Terminal + dashboard layout

3. **Check git status** to see what's currently being worked on

After reading, provide a brief summary:
- What's the current state of the project
- What files were recently modified
- What's working vs what needs work
- Any obvious next steps based on the "Needs Work" section in CLAUDE.md

Keep the summary concise - this is just to get oriented before starting work.
