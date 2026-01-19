# Phase 4: Todos Integration - Research

**Researched:** 2026-01-19
**Domain:** GSD todo file parsing and SwiftUI display
**Confidence:** HIGH

## Summary

GSD todos follow a well-defined file format in `.planning/todos/pending/`. Each todo is a markdown file with YAML frontmatter containing `title` and `area` fields. The daemon already has infrastructure for enriching state (git, PRs, skills), and the SwiftUI TodosPanel already exists but currently displays native Claude Code todos (which are being dropped per user decision).

**Primary recommendation:** Extend the daemon's `enricher.ts` to parse `.planning/todos/pending/*.md` files, extracting titles from frontmatter. Update the existing TodosPanel to display these GSD todos with ultra-minimal formatting (title only).

## Todo File Structure

### Directory Layout
```
.planning/
├── todos/
│   ├── pending/       # Active todos
│   │   ├── 2026-01-15-add-auth-refresh.md
│   │   └── 2026-01-18-fix-modal-zindex.md
│   └── done/          # Completed todos (moved, not deleted)
```

### File Format (from `/gsd:add-todo`)
```markdown
---
created: 2026-01-15T14:30
title: Add auth token refresh
area: api
files:
  - src/auth/token.ts:45
---

## Problem

[Problem description]

## Solution

[Approach hints or "TBD"]
```

### Key Fields for Display
| Field | Location | Use |
|-------|----------|-----|
| `title` | Frontmatter | **Display in panel** |
| `area` | Frontmatter | Could use for grouping (optional) |
| `created` | Frontmatter | Could use for sorting |
| Filename | `{date}-{slug}.md` | Fallback for title |

**Parsing approach:** Read `title:` from YAML frontmatter. If missing, derive from filename slug.

## Existing Infrastructure

### Daemon (terminaut-daemon)

**Already implemented:**
- `enricher.ts` - Enriches basic state with git, PRs, skills, GSD state
- `gsd-watcher.ts` - Watches `.planning/` directory for changes
- `types.ts` - Already has `TodoItem` interface

**GSD watcher watches:**
```typescript
// gsd-watcher.ts line 62-63
if (!["STATE.md", "ROADMAP.md", "PROJECT.md"].includes(filename)) return;
```

**Needs extension to:**
1. Watch `todos/pending/*.md` files
2. Parse todo titles from frontmatter
3. Include in enriched state

**Existing TodoItem type:**
```typescript
export interface TodoItem {
  content: string;           // Will use for title
  status: "pending" | "in_progress" | "completed";
  activeForm?: string;       // Not needed for GSD todos
}
```

### SwiftUI (TodosPanel.swift)

**Already implemented:**
- TodosPanel component with terminal aesthetic
- Status indicators (checkmark, arrow, circle)
- Handles empty state

**Current display:**
```swift
if let todos = state.todos, !todos.isEmpty {
    ForEach(todos) { todo in
        todoRow(todo)
    }
} else {
    Text(" (none)")
}
```

**Needs changes:**
1. Simplify to title-only display (per user decision)
2. Remove status indicators (GSD todos are always "pending" until moved to done/)
3. Update empty state message

### SessionState.swift

**Already has:**
```swift
var todos: [TodoItem]?

struct TodoItem: Codable, Identifiable {
    var id: String { content }
    let content: String
    let status: String
    let activeForm: String?
}
```

No changes needed - existing types work for GSD todos.

## Implementation Path

### Plan 1: Daemon Todo Parsing

**Objective:** Parse GSD todos from `.planning/todos/pending/` and include in state

**Tasks:**
1. Add `getGSDTodos()` function to enricher.ts
2. Parse `.md` files in `pending/` directory
3. Extract `title:` from YAML frontmatter
4. Map to existing `TodoItem` type with status="pending"
5. Update `gsd-watcher.ts` to watch `todos/pending/*.md`
6. Include todos in enriched state

**Parsing pattern:**
```typescript
async function getGSDTodos(cwd: string): Promise<TodoItem[]> {
  const todosDir = join(cwd, ".planning", "todos", "pending");
  const files = await readdir(todosDir); // catch if doesn't exist

  return Promise.all(
    files.filter(f => f.endsWith(".md")).map(async (file) => {
      const content = await readFile(join(todosDir, file), "utf-8");
      const titleMatch = content.match(/^title:\s*(.+)$/m);
      return {
        content: titleMatch?.[1] || file.replace(/^\d{4}-\d{2}-\d{2}-/, "").replace(".md", "").replace(/-/g, " "),
        status: "pending" as const,
      };
    })
  );
}
```

### Plan 2: SwiftUI Panel Update

**Objective:** Display GSD todos with ultra-minimal formatting

**Tasks:**
1. Simplify TodosPanel to show title only
2. Remove status indicators (all todos are pending)
3. Update empty state: "No todos" or "All clear"
4. Keep terminal aesthetic consistent with GSDPhasesPanel

**Updated display pattern:**
```swift
VStack(alignment: .leading, spacing: 2) {
    ForEach(todos) { todo in
        Text("- \(todo.content)")
            .font(.system(size: 15, design: .monospaced))
            .foregroundColor(.white)
            .lineLimit(1)
            .padding(.horizontal, 8)
    }
}
```

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| YAML parsing | Custom regex | Simple regex for `title:` line | GSD frontmatter is simple; full YAML parser is overkill |
| File watching | Custom watcher | Existing GSDWatcher | Already handles debouncing, recursive watch |
| State diffing | Custom diff | Existing differ.ts | Already handles arrays |

## Common Pitfalls

### Pitfall 1: Overcomplicating Parsing
**What goes wrong:** Trying to parse full YAML frontmatter
**Why it happens:** Wanting "proper" parsing
**How to avoid:** Simple regex `/^title:\s*(.+)$/m` is sufficient
**Warning signs:** Adding YAML parsing library

### Pitfall 2: Watching Wrong Directory
**What goes wrong:** Not triggering on todo changes
**Why it happens:** GSDWatcher only watches specific files
**How to avoid:** Update GSDWatcher to include `todos/pending/*.md` pattern
**Warning signs:** State updates on STATE.md change but not on todo changes

### Pitfall 3: Empty Directory Handling
**What goes wrong:** Crash when `todos/pending/` doesn't exist
**Why it happens:** Not all GSD projects have todos
**How to avoid:** Return empty array on ENOENT, create directory check
**Warning signs:** Error logs about missing directory

## Code Examples

### Frontmatter Extraction Pattern
```typescript
// Source: Verified from /gsd:add-todo.md command spec
function extractTitle(content: string, filename: string): string {
  // Try frontmatter first
  const match = content.match(/^title:\s*(.+)$/m);
  if (match) return match[1].trim();

  // Fallback: derive from filename
  // Format: 2026-01-15-add-auth-refresh.md
  return filename
    .replace(/^\d{4}-\d{2}-\d{2}-/, "")  // Remove date prefix
    .replace(/\.md$/, "")                 // Remove extension
    .replace(/-/g, " ");                  // Convert hyphens to spaces
}
```

### GSD Watcher Update Pattern
```typescript
// Source: Existing gsd-watcher.ts pattern
// Update the file filter to include todos
if (!filename?.endsWith(".md")) return;

// Expand from just core files to include todos
const isKeyFile = ["STATE.md", "ROADMAP.md", "PROJECT.md"].includes(basename(relativePath));
const isTodoFile = relativePath.startsWith("todos/pending/");

if (!isKeyFile && !isTodoFile) return;
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Native Claude Code todos | GSD todos only | Phase 4 (now) | Simpler, single source |
| Visual status indicators | Title only | Phase 4 (now) | Ultra-minimal per user |

## Open Questions

None - all questions resolved through code inspection and GSD command documentation.

## Sources

### Primary (HIGH confidence)
- `/Users/pete/.claude/commands/gsd/add-todo.md` - Authoritative todo file format
- `/Users/pete/.claude/commands/gsd/check-todos.md` - Todo parsing patterns
- `/Users/pete/Projects/terminaut-ghostty/daemon/src/enricher.ts` - Current enrichment patterns
- `/Users/pete/Projects/terminaut-ghostty/daemon/src/gsd-watcher.ts` - File watching patterns
- `/Users/pete/Projects/terminaut-ghostty/macos/Sources/Terminaut/Panels/TodosPanel.swift` - Existing panel

### Secondary (MEDIUM confidence)
- WebSearch: GSD framework documentation (kogumauk/get-shit-done-plus)

## Metadata

**Confidence breakdown:**
- Todo file format: HIGH - verified from local GSD command definitions
- Daemon infrastructure: HIGH - code inspection
- SwiftUI patterns: HIGH - code inspection

**Research date:** 2026-01-19
**Valid until:** 30 days (stable patterns, unlikely to change)
