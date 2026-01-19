# Phase 1: GSD Data Pipeline - Research

**Researched:** 2025-01-19
**Domain:** TypeScript/Bun daemon, Swift/SwiftUI, file watching, markdown parsing
**Confidence:** HIGH

## Summary

This phase establishes the data pipeline from GSD `.planning/` files through the terminaut-daemon to SwiftUI. The existing codebase already has the complete infrastructure in place: the daemon watches `~/.terminaut/states/*.json`, enriches state, and broadcasts via WebSocket. The Swift `SessionState` model already includes a `GSDState` struct, and the daemon's `enricher.ts` already has a `getGSDState()` function that parses `STATE.md`.

The main work is:
1. **Extend file watching** to `.planning/` directory (recursive, with debouncing)
2. **Parse additional files** (ROADMAP.md, PROJECT.md) for phase list and milestone info
3. **Add stage detection** from STATE.md Status field or file activity inference
4. **Extend GSD schema** with milestone, stage, and parsing error fields

**Primary recommendation:** Extend the existing daemon's `enricher.ts` to parse more GSD files and add a new file watcher for the `.planning/` directory (separate from the existing `~/.terminaut/states/` watcher).

## Standard Stack

The established libraries/tools for this domain:

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| **Bun** | 1.0+ | Runtime for daemon | Already used, fast, built-in fs.watch |
| **node:fs** | Built-in | File watching with `fs.watch()` | Native Bun support, uses FSEvents on macOS |
| **SwiftUI** | Latest | UI framework | Already used for Terminaut panels |
| **Combine** | Latest | Reactive state in Swift | Already used for SessionStateWatcher |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| **JSON.parse** | Built-in | Parse state files | Always for JSON files |
| **String.match/RegExp** | Built-in | Parse markdown files | For STATE.md, ROADMAP.md parsing |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| fs.watch | chokidar | More features but external dependency; Bun's fs.watch sufficient for this use case |
| RegExp parsing | markdown-it AST | More robust but overkill for structured GSD files with predictable format |

**Installation:**
No additional dependencies required - all built into Bun.

## Architecture Patterns

### Recommended Project Structure
```
daemon/src/
├── index.ts           # Main server (existing)
├── watcher.ts         # StateWatcher class (existing - watches ~/.terminaut/states/)
├── gsd-watcher.ts     # NEW: GSD file watcher (watches .planning/ directories)
├── enricher.ts        # State enrichment (existing - extend getGSDState)
├── gsd-parser.ts      # NEW: Parse STATE.md, ROADMAP.md, PROJECT.md
├── differ.ts          # State diffing (existing)
└── types.ts           # Type definitions (existing - extend GSDState)
```

### Pattern 1: Dual Watcher Architecture
**What:** Separate file watchers for different concerns
**When to use:** When watching multiple directory trees with different update frequencies
**Example:**
```typescript
// Existing: watches ~/.terminaut/states/ for session state
const stateWatcher = new StateWatcher({
  statesDir: STATES_DIR,
  debounceMs: 50,
  onStateChange: handleStateChange,
});

// NEW: watches .planning/ for GSD state
const gsdWatcher = new GSDWatcher({
  debounceMs: 100,  // Slightly higher - GSD files change less frequently
  onGSDChange: (cwd: string, gsdState: GSDState) => {
    // Merge with session state and broadcast
  },
});
```

### Pattern 2: Recursive Directory Watching with Bun
**What:** Use fs.watch with `recursive: true` for subdirectory changes
**When to use:** Watching `.planning/` which has nested structure
**Example:**
```typescript
// Source: Bun documentation (https://bun.sh/guides/read-file/watch)
import { watch } from "fs";

const watcher = watch(
  planningDir,
  { recursive: true },
  (event, relativePath) => {
    // Filter for files we care about
    if (relativePath?.endsWith(".md")) {
      handleGSDFileChange(join(planningDir, relativePath));
    }
  }
);
```

### Pattern 3: File Change Debouncing
**What:** Coalesce rapid file changes to avoid excessive processing
**When to use:** Always with file watchers - editors often write multiple times
**Example:**
```typescript
// Existing pattern in watcher.ts
private handleFileChange(filePath: string, filename: string): void {
  const watched = this.watchedFiles.get(filePath);

  // Clear existing debounce timer
  if (watched?.debounceTimer) {
    clearTimeout(watched.debounceTimer);
  }

  // Set new debounce timer
  const timer = setTimeout(async () => {
    await this.readAndEmit(filePath, filename);
  }, this.debounceMs);

  this.watchedFiles.set(filePath, {
    path: filePath,
    lastModified: Date.now(),
    debounceTimer: timer,
  });
}
```

### Anti-Patterns to Avoid
- **Polling instead of watching:** Never poll GSD files - always use fs.watch for efficiency
- **Parsing in Swift:** Never parse `.planning/` files in Swift - daemon does all file reading
- **Single watcher for everything:** Keep state watcher and GSD watcher separate for clarity

## Don't Hand-Roll

Problems that look simple but have existing solutions:

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| File watching | Custom FSEvents bindings | `fs.watch()` from Bun | Built-in, cross-platform, debouncing possible |
| JSON diffing | Custom deep diff | Existing `diffStates()` in differ.ts | Already handles all SessionState fields |
| WebSocket server | Raw socket handling | Bun.serve() WebSocket | Already implemented in index.ts |
| State broadcasting | Custom pub/sub | Existing broadcast() function | Already handles multiple clients |

**Key insight:** The existing daemon architecture handles all the hard parts. This phase is mostly extending existing code, not building new infrastructure.

## Common Pitfalls

### Pitfall 1: Recursive Watch on New Directories
**What goes wrong:** `fs.watch({ recursive: true })` may not detect files added to newly created subdirectories
**Why it happens:** Known Bun issue (#15939) - recursive option doesn't expand dynamically
**How to avoid:** For `.planning/`, directories are created at project init, not during execution. If issue occurs, restart watcher on new directory detection.
**Warning signs:** File changes in new subdirectories not triggering callbacks

### Pitfall 2: Race Condition on File Write
**What goes wrong:** Reading file while it's being written yields partial/corrupt data
**Why it happens:** Editors and scripts write atomically using temp files, but fs.watch fires on rename
**How to avoid:** Existing pattern - wrap JSON.parse in try/catch, retry on error, use debouncing
**Warning signs:** Occasional parse errors in logs followed by success on next change

### Pitfall 3: Missing Project Path Context
**What goes wrong:** GSD watcher doesn't know which project's `.planning/` changed
**Why it happens:** Multiple projects can be open, each has its own `.planning/`
**How to avoid:** Track cwd-to-project mapping from session state. When session state arrives with cwd, also watch that project's `.planning/` directory.
**Warning signs:** GSD state updating for wrong project

### Pitfall 4: WebSocket Message Size
**What goes wrong:** Large GSD state (many phases, plans) causes WebSocket issues
**Why it happens:** Sending full state on every change
**How to avoid:** CONTEXT.md specifies "send full GSD state on every change" which is acceptable since GSD state is small (few KB at most). Monitor message sizes.
**Warning signs:** WebSocket delays or disconnections

## Code Examples

Verified patterns from existing codebase:

### Existing GSD State Parser (enricher.ts)
```typescript
// Source: daemon/src/enricher.ts lines 304-360
async function getGSDState(cwd: string): Promise<GSDState | undefined> {
  try {
    const stateFile = join(cwd, ".planning", "STATE.md");
    const content = await readFile(stateFile, "utf-8");

    const gsd: GSDState = {};

    // Parse "Phase: X of Y (Phase name)"
    const phaseMatch = content.match(/Phase:\s*(\d+)\s*of\s*(\d+)\s*\(([^)]+)\)/);
    if (phaseMatch) {
      gsd.phase = parseInt(phaseMatch[1]);
      gsd.totalPhases = parseInt(phaseMatch[2]);
      gsd.phaseName = phaseMatch[3].trim();
    }

    // Parse "Plan: A of B in current phase"
    const planMatch = content.match(/Plan:\s*(\d+)\s*of\s*(\d+)/);
    if (planMatch) {
      gsd.plan = parseInt(planMatch[1]);
      gsd.totalPlans = parseInt(planMatch[2]);
    }

    // ... more parsing
    return gsd;
  } catch {
    return undefined;
  }
}
```

### Existing SessionState GSD Fields (Swift)
```swift
// Source: macos/Sources/Terminaut/SessionState.swift lines 28-63
struct GSDState: Codable {
    var phase: Int?
    var totalPhases: Int?
    var phaseName: String?
    var plan: Int?
    var totalPlans: Int?
    var status: String?  // "Ready to plan" | "Planning" | "Ready to execute" | etc.
    var progress: Int?   // 0-100
    var lastActivity: String?
    var coreValue: String?

    var phaseDisplay: String? {
        guard let p = phase, let t = totalPhases else { return nil }
        if let name = phaseName {
            return "Phase \(p)/\(t): \(name)"
        }
        return "Phase \(p)/\(t)"
    }
}
```

### Existing WebSocket Diff Broadcast (index.ts)
```typescript
// Source: daemon/src/index.ts lines 83-107
function broadcast(project: string, fullState: SessionState, changes: Partial<SessionState>): void {
  const timestamp = new Date().toISOString();

  const diffMessage: WebSocketMessage = {
    type: "diff",
    project,
    diff: changes,
    timestamp,
  };

  const messageStr = JSON.stringify(diffMessage);

  for (const client of clients) {
    if (client.readyState === WebSocket.OPEN) {
      client.send(messageStr);
    }
  }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Polling files | FSEvents via fs.watch | Always was this way in daemon | Efficient CPU usage |
| Full state sync | Diff-based updates | Already implemented | Lower bandwidth |

**Deprecated/outdated:**
- None - the existing daemon architecture is current and well-designed

## New Fields Needed

Based on CONTEXT.md decisions, these fields need to be added to GSDState:

### TypeScript (daemon/src/types.ts)
```typescript
export interface GSDState {
  // Existing fields
  phase?: number;
  totalPhases?: number;
  phaseName?: string;
  plan?: number;
  totalPlans?: number;
  status?: string;
  progress?: number;
  lastActivity?: string;
  coreValue?: string;

  // NEW fields for Phase 1
  stage?: string;           // "Map" | "Init" | "Discuss" | "Plan" | "Execute" | "Verify" | "Unknown"
  milestone?: {             // From PROJECT.md "What This Is" section
    name: string;
    description: string;
  };
  parseError?: string;      // Surface parsing failures to UI
  phases?: PhaseInfo[];     // List of all phases from ROADMAP.md
}

export interface PhaseInfo {
  number: number;
  name: string;
  status: "pending" | "current" | "complete";
  planCount?: number;
  plansComplete?: number;
}
```

### Swift (macos/Sources/Terminaut/SessionState.swift)
```swift
struct GSDState: Codable {
    // Existing fields...

    // NEW fields
    var stage: String?           // "Map", "Init", "Discuss", "Plan", "Execute", "Verify"
    var milestone: Milestone?
    var parseError: String?
    var phases: [PhaseInfo]?

    struct Milestone: Codable {
        let name: String
        let description: String
    }

    struct PhaseInfo: Codable {
        let number: Int
        let name: String
        let status: String  // "pending", "current", "complete"
        let planCount: Int?
        let plansComplete: Int?
    }
}
```

## Stage Detection Strategy

Per CONTEXT.md, stage detection should map GSD commands to display names:
- `map-codebase` -> "Map"
- `new-project` -> "Init"
- `discuss-phase` -> "Discuss"
- `plan-phase` -> "Plan"
- `execute-phase` -> "Execute"
- `verify-work` -> "Verify"

**Recommended approach:** Parse `Status` field from STATE.md:
```
Status: Ready to plan    -> stage = "Plan"
Status: Planning         -> stage = "Plan"
Status: Ready to execute -> stage = "Execute"
Status: In progress      -> stage = "Execute"
Status: Phase complete   -> stage = "Verify"
```

When idle or ambiguous, show last known stage from previous detection.

**Implementation:**
```typescript
function detectStage(status: string | undefined): string {
  if (!status) return "Unknown";

  const s = status.toLowerCase();
  if (s.includes("map")) return "Map";
  if (s.includes("init") || s.includes("question") || s.includes("research") || s.includes("requirement")) return "Init";
  if (s.includes("discuss")) return "Discuss";
  if (s.includes("plan")) return "Plan";
  if (s.includes("execute") || s.includes("progress")) return "Execute";
  if (s.includes("verify") || s.includes("complete")) return "Verify";

  return "Unknown";
}
```

## File Parsing Patterns

### STATE.md Format
```markdown
Phase: 1 of 8 (GSD Data Pipeline)
Plan: 0 of 3 in current phase
Status: Ready to plan
Last activity: 2025-01-19 - Roadmap created
Progress: [----------] 0%
**Core value:** See where you are in a project without deciphering abstract numbers
```

### ROADMAP.md Format
```markdown
## Phases
- [ ] **Phase 1: GSD Data Pipeline** - Establish end-to-end data flow
- [x] **Phase 2: Completed Phase** - Already done
```

### PROJECT.md Format
```markdown
# Terminaut GSD Integration

## What This Is
[First paragraph becomes milestone name]
[Rest becomes milestone description]
```

## Relative Time Formatting

Per CONTEXT.md, `lastActivity` should be formatted as relative time by daemon:

```typescript
function formatRelativeTime(timestamp: string): string {
  // timestamp format: "2025-01-19"
  const date = new Date(timestamp);
  const now = new Date();
  const diffMs = now.getTime() - date.getTime();
  const diffMins = Math.floor(diffMs / 60000);
  const diffHours = Math.floor(diffMs / 3600000);
  const diffDays = Math.floor(diffMs / 86400000);

  if (diffMins < 1) return "just now";
  if (diffMins < 60) return `${diffMins} minutes ago`;
  if (diffHours < 24) return `${diffHours} hours ago`;
  if (diffDays === 1) return "yesterday";
  return `${diffDays} days ago`;
}
```

## Open Questions

Things that couldn't be fully resolved:

1. **GSD Watcher Trigger**
   - What we know: State watcher is triggered by session state file changes
   - What's unclear: Should GSD watcher run independently, or only when a session is active?
   - Recommendation: GSD watcher should activate when session state arrives with a cwd, watch that project's `.planning/`, and deactivate when session ends

2. **Multiple Projects**
   - What we know: Multiple Terminaut sessions can be active
   - What's unclear: Should one daemon watch multiple `.planning/` directories?
   - Recommendation: Yes - track active cwds from session states, watch each `.planning/`

## Sources

### Primary (HIGH confidence)
- Existing daemon codebase: `daemon/src/` (index.ts, watcher.ts, enricher.ts, types.ts, differ.ts)
- Existing Swift models: `macos/Sources/Terminaut/SessionState.swift`
- Existing sync script: `config/terminaut-sync.sh`
- Bun documentation: https://bun.sh/guides/read-file/watch

### Secondary (MEDIUM confidence)
- CONTEXT.md decisions for Phase 1
- PROJECT.md, STATE.md, ROADMAP.md file formats from `.planning/`

### Tertiary (LOW confidence)
- Bun fs.watch recursive bug: https://github.com/oven-sh/bun/issues/15939 (may not apply to macOS)

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - Using existing Bun/Swift stack, no new dependencies
- Architecture: HIGH - Extending proven patterns from existing daemon
- Pitfalls: MEDIUM - Bun recursive watch issue needs monitoring
- File parsing: HIGH - Existing regex patterns work, formats are predictable

**Research date:** 2025-01-19
**Valid until:** 2025-02-19 (30 days - stable domain)
