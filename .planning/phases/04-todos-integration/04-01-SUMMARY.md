---
phase: 04-todos-integration
plan: 01
subsystem: ui
tags: [swift, typescript, bun, websocket, gsd, todos]

# Dependency graph
requires:
  - phase: 01-gsd-data-pipeline
    provides: GSD file watching and state enrichment infrastructure
provides:
  - GSD todo parsing from .planning/todos/pending/
  - TodosPanel displays GSD todos with ultra-minimal formatting
  - File watcher triggers on todo file changes
affects: [05-vitals-panel, 06-navigation]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - TodoItem reused across GSD and session state
    - Title extraction from YAML frontmatter with filename fallback

key-files:
  modified:
    - daemon/src/enricher.ts
    - daemon/src/gsd-watcher.ts
    - daemon/src/types.ts
    - macos/Sources/Terminaut/Panels/TodosPanel.swift
    - macos/Sources/Terminaut/SessionState.swift

key-decisions:
  - "GSD todos only - skip native Claude Code todos per user decision"
  - "Extract title from YAML frontmatter, fallback to filename derivation"
  - "Display title only with dash prefix: '- {title}'"
  - "All todos shown - no truncation or overflow"

patterns-established:
  - "TodoItem type shared between GSDState.todos and SessionState.todos"
  - "File watcher pattern: isKeyFile || isTodoFile for flexible filtering"

# Metrics
duration: 6min
completed: 2026-01-19
---

# Phase 4 Plan 1: GSD Todos Integration Summary

**GSD todos from .planning/todos/pending/ parsed by daemon enricher and displayed in TodosPanel with ultra-minimal title-only formatting**

## Performance

- **Duration:** 6 min
- **Started:** 2026-01-19T22:54:43Z
- **Completed:** 2026-01-19T23:01:11Z
- **Tasks:** 3
- **Files modified:** 5

## Accomplishments
- `getGSDTodos()` function parses todo files from `.planning/todos/pending/`
- GSD watcher triggers state refresh when todo files change
- TodosPanel simplified to show GSD todos with title-only display
- Swift GSDState updated to include todos array

## Task Commits

Each task was committed atomically:

1. **Task 1: Add getGSDTodos() to daemon enricher** - `448243900` (feat)
2. **Task 2: Update GSD watcher to include todos directory** - `09bc87861` (feat)
3. **Task 3: Simplify TodosPanel for GSD todos** - `f09003935` (feat)

## Files Created/Modified
- `daemon/src/enricher.ts` - Added getGSDTodos() to parse todo files
- `daemon/src/gsd-watcher.ts` - Added isTodoFile check to filter
- `daemon/src/types.ts` - Added todos field to GSDState interface
- `macos/Sources/Terminaut/Panels/TodosPanel.swift` - Simplified to show gsd.todos
- `macos/Sources/Terminaut/SessionState.swift` - Added todos field to Swift GSDState

## Decisions Made
- GSD todos only - native Claude Code todos skipped per user decision in CONTEXT.md
- Title extraction uses YAML frontmatter `title:` field first, then derives from filename
- Display format: `- {title}` with white text, single line
- Empty state shows "(none)" in gray

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
- Daemon restart required after code changes - initial testing showed old code running
- Swift build initially failed because GSDState.todos field was missing from SessionState.swift

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Todo integration complete and building
- Ready for plan 02 (interactive todo completion) or next phase
- Daemon includes all GSD enrichment (phases, todos)

---
*Phase: 04-todos-integration*
*Completed: 2026-01-19*
