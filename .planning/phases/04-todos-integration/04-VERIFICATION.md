---
phase: 04-todos-integration
verified: 2026-01-19T23:30:00Z
status: passed
score: 3/3 must-haves verified
---

# Phase 4: Todos Integration Verification Report

**Phase Goal:** Users see GSD todos in control panel
**Verified:** 2026-01-19T23:30:00Z
**Status:** passed
**Re-verification:** No - initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | GSD todos from .planning/todos/pending/ are displayed in panel | VERIFIED | getGSDTodos() in enricher.ts reads directory, assigns to gsd.todos (line 569) |
| 2 | Each todo shows title only (ultra-minimal display) | VERIFIED | TodosPanel.swift shows "- {title}" format, no status indicators (line 27) |
| 3 | All todos are shown (no truncation) | VERIFIED | ForEach iterates all todos, no limit or "N more" pattern |

**Score:** 3/3 truths verified

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `daemon/src/enricher.ts` | getGSDTodos() function | VERIFIED | Lines 299-318: reads todos/pending/, extracts title from YAML or filename |
| `daemon/src/gsd-watcher.ts` | todos/pending in watch filter | VERIFIED | Line 66: `isTodoFile = relativePath.includes("todos/pending/")` |
| `daemon/src/types.ts` | todos field in GSDState | VERIFIED | Line 77: `todos?: TodoItem[]` |
| `macos/Sources/Terminaut/Panels/TodosPanel.swift` | reads gsd?.todos | VERIFIED | Line 8: `state.gsd?.todos ?? []` |
| `macos/Sources/Terminaut/SessionState.swift` | GSDState.todos field | VERIFIED | Line 46: `var todos: [TodoItem]?` |

### Key Link Verification

| From | To | Via | Status | Details |
|------|-----|-----|--------|---------|
| enricher.ts | GSDState.todos | getGSDTodos() assignment | WIRED | Line 553: calls getGSDTodos(cwd), line 569: assigns to gsd.todos |
| gsd-watcher.ts | enricher callback | onGSDChange trigger | WIRED | Lines 66-68: isTodoFile check triggers handleFileChange -> onGSDChange |
| TodosPanel.swift | state.gsd?.todos | View property | WIRED | Line 8: `state.gsd?.todos ?? []` |
| TodosPanel | TerminautRootView | View composition | WIRED | Line 256: `TodosPanel(state: stateWatcher.state)` |

### Requirements Coverage

| Requirement | Status | Notes |
|-------------|--------|-------|
| TODO-01: GSD todos displayed | SATISFIED | Todos from .planning/todos/pending/ shown in panel |
| TODO-02: Native todos | N/A | Dropped per user decision |
| TODO-03: Interactive completion | N/A | Dropped per user decision |

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| (none) | - | - | - | No stub patterns or TODOs found in implementation |

### Human Verification Required

#### 1. Todo Display Test
**Test:** Create a todo file in .planning/todos/pending/ and verify it appears in TodosPanel
**Expected:** Todo title appears in panel as "- {title}"
**Why human:** Requires running app and visual inspection

#### 2. Empty State Test
**Test:** Open project without .planning/todos/pending/ directory
**Expected:** Panel shows "(none)" in gray
**Why human:** Requires visual confirmation of empty state styling

#### 3. File Update Test
**Test:** Add/modify/delete todo file while app is running
**Expected:** Panel updates within ~1 second via WebSocket
**Why human:** Requires real-time observation of reactive updates

### Summary

All must-haves verified:

1. **getGSDTodos()** - Parses .planning/todos/pending/*.md files, extracts title from YAML frontmatter or derives from filename
2. **gsd-watcher** - Watches todos/pending/ directory, triggers state refresh on changes
3. **TodosPanel** - Displays todos with ultra-minimal "- {title}" format, no truncation
4. **Data flow complete** - enricher.ts -> types.ts -> SessionState.swift -> TodosPanel.swift

Note: The todos/pending/ directory does not currently exist in this project, so human testing should create test files to verify end-to-end flow.

---

*Verified: 2026-01-19T23:30:00Z*
*Verifier: Claude (gsd-verifier)*
