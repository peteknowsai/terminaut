# Phase 3: Phase Hierarchy Display - Research

**Researched:** 2026-01-19
**Domain:** SwiftUI list rendering, GSD state display, terminal-aesthetic UI
**Confidence:** HIGH

## Summary

Phase 3 builds the phase hierarchy display directly on Phase 1 and 2 infrastructure. The Swift `GSDState` struct already contains a `phases: [PhaseInfo]` array with each phase's number, name, and status ("pending", "current", "complete"). The daemon parses ROADMAP.md to populate this array. Phase 2 established the GSDStatusBanner pattern and muted terminal color palette. Phase 3 adds a compact phase list below the GSDStatusBanner, auto-expanding the current phase to show plan names, plus an ASCII progress bar at the bottom.

**Key finding:** The daemon currently provides `PhaseInfo` with `planCount` and `plansComplete` fields, but does NOT parse individual plan names from phase directories. The CONTEXT.md decision specifies "Plan name only (no plan IDs or numbers)" with "Max 5 plans visible, then '+ N more' for overflow." This requires extending the daemon to read *-PLAN.md files from each phase directory and extract plan names.

**Primary recommendation:** Create a new `GSDPhasesPanel` view in `macos/Sources/Terminaut/Panels/` that renders the phase list with status indicators, auto-expands current phase showing plan names, and includes an ASCII progress bar. The panel should gracefully handle missing GSD data by showing "No GSD project" when `state.gsd` is nil.

## Existing Infrastructure

### From Phase 1: Data Pipeline

**TypeScript types (daemon/src/types.ts):**
```typescript
export interface PhaseInfo {
  number: number;
  name: string;
  status: "pending" | "current" | "complete";
  planCount?: number;
  plansComplete?: number;
}

export interface GSDState {
  phase?: number;           // Current phase number
  totalPhases?: number;     // Total phase count
  phaseName?: string;       // Current phase name
  progress?: number;        // 0-100 completion percentage
  lastActivity?: string;    // Relative time from daemon
  phases?: PhaseInfo[];     // All phases from ROADMAP.md
  // ... other fields
}
```

**Swift types (SessionState.swift):**
```swift
struct PhaseInfo: Codable, Identifiable {
    var id: Int { number }
    let number: Int
    let name: String
    let status: String  // "pending" | "current" | "complete"
    let planCount: Int?
    let plansComplete: Int?

    var isPending: Bool { status == "pending" }
    var isCurrent: Bool { status == "current" }
    var isComplete: Bool { status == "complete" }
}
```

**Daemon parsing (enricher.ts):**
- `parseRoadmap(cwd)` parses ROADMAP.md with regex: `/- \[([ x])\] \*\*Phase (\d+): ([^*]+)\*\*/g`
- Sets `status: "complete"` for `[x]`, otherwise `"pending"`
- Overwrites to `"current"` when `p.number === gsd.phase`
- Does NOT currently parse plan names from phase directories

### From Phase 2: Status Header

**GSDStatusBanner pattern (TerminautRootView.swift):**
```swift
struct GSDStatusBanner: View {
    let gsd: SessionState.GSDState
    // ALL CAPS stage display, muted terminal colors
    // stageColor uses switch on gsd.stage
}
```

**Stage color palette (muted terminal colors):**
| Stage | Color | RGB |
|-------|-------|-----|
| Map | Muted purple | (0.6, 0.4, 0.8) |
| Init | Muted blue | (0.4, 0.5, 0.8) |
| Discuss | Muted cyan | (0.4, 0.7, 0.8) |
| Plan | Muted green | (0.4, 0.7, 0.5) |
| Execute | Muted orange | (0.9, 0.6, 0.3) |
| Verify | Muted mint | (0.5, 0.8, 0.7) |

### Panel Patterns from Existing Panels

**TodosPanel pattern:**
```swift
VStack(alignment: .leading, spacing: 0) {
    Divider()...
    Text("HEADER").font(.system(size: 17, design: .monospaced))
    if let items = state.items, !items.isEmpty {
        VStack { ForEach(items) { ... } }
    } else {
        Text(" (none)")
    }
}
```

**PanelStyles.swift utilities:**
- `asciiProgressBar(percent:width:)` - Returns `[████████░░░░░░░░]` string
- `StatusChar.completed` = `[checkmark]`, `.inProgress` = `[>]`, `.pending` = `[ ]`
- `panelHeader(_ title:)` - Gray ALL CAPS header
- `tuiSeparator()` - Box-drawing horizontal line

## Data Flow

```
.planning/ROADMAP.md
        |
        v
daemon/enricher.ts::parseRoadmap()
        |
        v
PhaseInfo[] with number/name/status
        |
        v
WebSocket push to Swift
        |
        v
SessionState.GSDState.phases
        |
        v
GSDPhasesPanel (NEW)
```

**Current gap:** Plan names are not in the data flow. The daemon needs extension:

```
.planning/phases/NN-name/*.md-PLAN.md files
        |
        v
NEW: parsePlanNames(cwd, phaseNumber)
        |
        v
PhaseInfo.planNames?: string[]  (NEW field)
        |
        v
Swift PhaseInfo.planNames: [String]?
        |
        v
Display under expanded current phase
```

## Implementation Path

### Plan 1: Extend Daemon to Parse Plan Names

**What:** Add `planNames: string[]` to PhaseInfo, implement parser for phase directories.

**Pattern for parsing plan names from PLAN.md files:**
- Files match: `NN-MM-PLAN.md` (e.g., `01-01-PLAN.md`, `01-02-PLAN.md`)
- Plan name extraction: First H1 header or `<objective>` first sentence
- Fallback: Use filename if no header found

**TypeScript change:**
```typescript
export interface PhaseInfo {
  // existing...
  planNames?: string[];  // NEW: ordered list of plan names
}
```

**Swift change:**
```swift
struct PhaseInfo: Codable, Identifiable {
    // existing...
    let planNames: [String]?  // NEW
}
```

### Plan 2: Build GSDPhasesPanel

**What:** SwiftUI panel displaying phase list with status indicators, expandable current phase.

**Layout per CONTEXT.md:**
```
  checkmark 1. GSD Data Pipeline          (dimmed, complete)
  diamond   2. GSD Status Header          (dimmed, complete)
  diamond   3. Phase Hierarchy Display    (highlighted background, current)
              > Extend daemon for plan names    (bold = in progress)
              > Build GSDPhasesPanel
              > Add progress bar
  circle    4. Todos Integration          (pending)
  ...

  [progressBar 25%]
```

**Status indicators:**
| Status | Character | Color |
|--------|-----------|-------|
| Complete | checkmark | Muted green |
| Current | diamond | Muted orange |
| Pending | circle | Gray |

**Key behaviors:**
- Only current phase expands (no tap-to-expand others)
- Max 5 plans visible, "+ N more" for overflow
- Current plan (if known) displayed in bold
- Completed phases have dimmed (lighter gray) text

### Plan 3: Add Progress Bar and Empty State

**What:** ASCII progress bar below phase list, handle missing GSD data.

**Progress bar (from CONTEXT.md):**
```
[filledBlocks + emptyBlocks] XX%
```
- Use existing `asciiProgressBar(percent:width:)` from PanelStyles
- Place below phase list
- Color based on progress (green < 60%, orange < 80%, red >= 80%)

**Empty state:**
- When `state.gsd == nil`: Show "No GSD project" message
- When `state.gsd.phases == nil` or empty: Show "No phases defined"

## Architecture Patterns

### Recommended File Structure

```
macos/Sources/Terminaut/Panels/
    GSDPhasesPanel.swift   (NEW - main component)
    PanelStyles.swift      (existing - reuse utilities)
```

### View Composition Pattern

```swift
struct GSDPhasesPanel: View {
    let state: SessionState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider()...

            // Phase list
            if let gsd = state.gsd, let phases = gsd.phases, !phases.isEmpty {
                PhaseListView(phases: phases, currentPhase: gsd.phase)
                ProgressBarView(progress: gsd.progress ?? 0)
            } else if state.gsd != nil {
                Text(" No phases defined")...
            } else {
                Text(" No GSD project")...
            }
        }
    }
}

struct PhaseListView: View {
    let phases: [SessionState.GSDState.PhaseInfo]
    let currentPhase: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(phases) { phase in
                PhaseRow(phase: phase, isCurrent: phase.number == currentPhase)
                if phase.isCurrent {
                    PlanListView(planNames: phase.planNames ?? [])
                }
            }
        }
    }
}
```

### Anti-Patterns to Avoid

- **Over-nesting:** Keep view hierarchy flat, extract only when reusable
- **Heavy computed properties:** Pre-compute status indicators, don't recalculate in body
- **Missing optional handling:** Always guard `state.gsd` and `gsd.phases`

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Progress bar | Custom drawing | `asciiProgressBar()` | Already exists in PanelStyles |
| Status indicators | SF Symbols | ASCII chars checkmark/diamond/circle | Terminal aesthetic per CONTEXT.md |
| Color palette | New colors | Stage colors from Phase 2 | Consistency |
| List rendering | Manual loops | ForEach with Identifiable | SwiftUI optimization |

## Common Pitfalls

### Pitfall 1: Data Race on WebSocket Updates
**What goes wrong:** UI crashes when phases array updates mid-render
**Why it happens:** WebSocket pushes from background queue
**How to avoid:** `@Published` properties automatically dispatch to main
**Warning signs:** Crashes mentioning "publishing changes from background"

### Pitfall 2: Forgetting Optional Unwrapping
**What goes wrong:** Force unwrap crashes on nil GSD data
**Why it happens:** New projects or non-GSD projects have no .planning/
**How to avoid:** Always use `if let` guards, never force unwrap `!`
**Warning signs:** "Unexpectedly found nil" crashes

### Pitfall 3: Stale Current Phase Indicator
**What goes wrong:** Multiple phases show as "current"
**Why it happens:** Daemon sets status to "current" based on gsd.phase, not mutually exclusive
**How to avoid:** Trust single-source: `phase.isCurrent` computed from status
**Warning signs:** Two phases highlighted simultaneously

### Pitfall 4: Plan List Overflow
**What goes wrong:** Too many plans break layout
**Why it happens:** Some phases have 10+ plans
**How to avoid:** Implement "+ N more" truncation per CONTEXT.md
**Warning signs:** Panel content overflows or squashes

## Code Examples

### Phase Row with Status Indicator
```swift
// Source: Pattern from TodosPanel + CONTEXT.md decisions
struct PhaseRow: View {
    let phase: SessionState.GSDState.PhaseInfo
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(statusIndicator)
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(statusColor)

            Text("\(phase.number). \(phase.name)")
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(textColor)
                .lineLimit(1)
        }
        .padding(.vertical, 1)
        .padding(.horizontal, 8)
        .background(isCurrent ? Color.orange.opacity(0.1) : Color.clear)
    }

    private var statusIndicator: String {
        if phase.isComplete { return "checkmark" }
        if phase.isCurrent { return "diamond" }
        return "circle"
    }

    private var statusColor: Color {
        if phase.isComplete { return Color(red: 0.4, green: 0.7, blue: 0.5) }  // Muted green
        if phase.isCurrent { return Color(red: 0.9, green: 0.6, blue: 0.3) }   // Muted orange
        return .gray
    }

    private var textColor: Color {
        phase.isComplete ? .gray.opacity(0.6) : .white
    }
}
```

### Plan List with Overflow
```swift
// Source: CONTEXT.md "Max 5 plans visible, then '+ N more'"
struct PlanListView: View {
    let planNames: [String]
    let currentPlanIndex: Int?  // Which plan is in progress (bold)

    private let maxVisible = 5

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            ForEach(Array(visiblePlans.enumerated()), id: \.offset) { index, name in
                HStack(spacing: 0) {
                    Text("    > ")  // Indentation
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.gray)

                    Text(name)
                        .font(.system(size: 14, weight: isCurrent(index) ? .bold : .regular, design: .monospaced))
                        .foregroundColor(isCurrent(index) ? .white : .gray)
                        .lineLimit(1)
                }
            }

            if planNames.count > maxVisible {
                Text("    + \(planNames.count - maxVisible) more")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.6))
            }
        }
        .padding(.leading, 8)
    }

    private var visiblePlans: [String] {
        Array(planNames.prefix(maxVisible))
    }

    private func isCurrent(_ index: Int) -> Bool {
        currentPlanIndex == index
    }
}
```

### Progress Bar Row
```swift
// Source: PanelStyles.swift + CONTEXT.md
struct ProgressBarRow: View {
    let progress: Int  // 0-100

    var body: some View {
        HStack(spacing: 0) {
            Text(asciiProgressBar(percent: Double(progress), width: 10))
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(progressColor)

            Text(String(format: " %d%%", progress))
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(progressColor)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
    }

    private var progressColor: Color {
        if progress >= 80 { return .red }
        if progress >= 60 { return .orange }
        return .green
    }
}
```

## Open Questions

1. **Current plan detection**
   - What we know: `gsd.plan` gives current plan number (1-based)
   - What's unclear: How to match plan number to plan name in expanded list
   - Recommendation: Use index matching (plan 1 = index 0), daemon already provides order

2. **Plan name extraction**
   - What we know: Plan files follow `NN-MM-PLAN.md` pattern
   - What's unclear: Best source for human-readable name (H1 header vs objective)
   - Recommendation: Parse first H1 after frontmatter, fallback to objective tag content

3. **CONTEXT.md says no "last activity" timestamp**
   - What we know: STAT-07 requires it, but user decision overrides
   - What's unclear: Should we still keep the field for future use?
   - Recommendation: Skip displaying it per user decision, data still available if needed later

## Sources

### Primary (HIGH confidence)
- `macos/Sources/Terminaut/SessionState.swift` - Current GSDState and PhaseInfo structs
- `daemon/src/types.ts` - TypeScript interface definitions
- `daemon/src/enricher.ts` - Existing parsing implementation
- `macos/Sources/Terminaut/TerminautRootView.swift` - GSDStatusBanner and ControlPanelView
- `macos/Sources/Terminaut/Panels/PanelStyles.swift` - asciiProgressBar and panel utilities
- `.planning/phases/03-phase-hierarchy-display/03-CONTEXT.md` - User decisions

### Secondary (MEDIUM confidence)
- `macos/Sources/Terminaut/Panels/TodosPanel.swift` - Panel rendering pattern
- `macos/Sources/Terminaut/Panels/GitPanel.swift` - List with ForEach pattern
- `.planning/phases/01-gsd-data-pipeline/01-03-SUMMARY.md` - Phase 1 completion details
- `.planning/phases/02-gsd-status-header/02-01-SUMMARY.md` - Phase 2 completion details

## Metadata

**Confidence breakdown:**
- Existing infrastructure: HIGH - Direct code inspection
- SwiftUI patterns: HIGH - Existing panel code serves as templates
- Daemon extension: MEDIUM - Pattern clear, implementation details TBD
- Plan name parsing: MEDIUM - File structure known, extraction logic needs implementation

**Research date:** 2026-01-19
**Valid until:** 2026-02-19 (30 days - stable infrastructure)
