# Phase 2: GSD Status Header - Research

**Researched:** 2026-01-19
**Domain:** SwiftUI panel layout, GSD state display
**Confidence:** HIGH

## Summary

Phase 2 builds directly on Phase 1's complete data pipeline. The infrastructure for GSD state (stage, milestone, phases) already flows from `.planning/` files through the daemon to Swift via WebSocket. The current `GSDStatusBanner` component exists but doesn't match the Phase 2 CONTEXT.md requirements - it displays a verbose status-based format rather than the compact stage-first layout specified.

The implementation requires replacing the existing `GSDStatusBanner` with a new component that follows the terminal aesthetic: ALL CAPS stage, milestone name, and "up next" command in a compact 3-line layout. The daemon already provides the `stage` field (Map/Init/Discuss/Plan/Execute/Verify) and `milestone` - we just need to add the "up next" command derivation logic.

**Primary recommendation:** Modify `GSDStatusBanner` in `TerminautRootView.swift` to match the new layout spec, adding stage-to-next-command mapping logic.

## Existing Infrastructure

### Phase 1 Deliverables We Build On

| Component | Location | What It Provides |
|-----------|----------|------------------|
| `GSDState` struct | `SessionState.swift` lines 29-108 | `stage`, `milestone`, `phase`, `phaseName`, `phases` fields |
| `stageDisplay` computed | `SessionState.swift` lines 91-102 | Returns stage name without emoji (Map, Init, etc.) |
| `Milestone` struct | `SessionState.swift` lines 48-51 | `name` and `description` fields |
| `PhaseInfo` struct | `SessionState.swift` lines 53-64 | Phase number, name, status for phase list |
| `detectStage()` | `enricher.ts` lines 304-314 | Maps status string to stage enum |
| `GSDWatcher` | `gsd-watcher.ts` | Watches `.planning/` for changes, triggers re-enrichment |

### Data Already Available

The daemon parses and provides:

```typescript
// From daemon/src/types.ts
interface GSDState {
  stage?: string;           // "Map" | "Init" | "Discuss" | "Plan" | "Execute" | "Verify"
  milestone?: Milestone;    // { name: string, description: string }
  phase?: number;           // Current phase number
  phaseName?: string;       // Current phase name
  phases?: PhaseInfo[];     // All phases from ROADMAP.md
  ...
}
```

**What's missing:** The "up next" command string isn't computed anywhere - needs to be derived from stage + phase number in Swift.

## SwiftUI Panel Structure

### Current Component Hierarchy

```
ControlPanelView (lines 224-350)
  ├── projectHeader (project name, path, back button)
  ├── GSDStatusBanner (if gsd exists) ← MODIFY THIS
  ├── ScrollView
  │   ├── ContextPanel
  │   ├── QuotaPanel
  │   ├── BranchPanel
  │   ├── TodosPanel
  │   ├── GitPanel
  │   ├── SkillsPanel
  │   ├── TasksPanel
  │   └── StashedWorkPanel
  └── appVersion footer
```

### Current GSDStatusBanner (lines 544-630)

The existing banner doesn't match Phase 2 spec:

```swift
// Current (WRONG for Phase 2):
GSD ► READY TO PLAN
Phase 1/4: GSD Data Pipeline  Plan 0/2
[░░░░░░░░░░░░░░░░░░░░] 12%
```

```
// Phase 2 spec (CORRECT):
PLAN
Milestone 1: GSD Integration
up next: "/execute-phase 2"
```

### Panel Style Conventions

From `PanelStyles.swift`:

| Style Element | Value |
|---------------|-------|
| Font | `.system(size: 17, design: .monospaced)` |
| Label color | `.gray` |
| Value color | `.white` |
| Background | `Color.clear` or `Color.black` |
| Horizontal padding | 8 |
| Vertical padding | 2-4 |

From CONTEXT.md:
- Stage: ALL CAPS, subtle color per stage
- Milestone: dimmer/secondary styling
- No horizontal divider (just spacing)

## Stage Detection Approach

### Current Implementation (HIGH confidence)

Stage detection happens in daemon `enricher.ts`:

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

This uses keyword matching on the `status` field from STATE.md, as decided in STATE.md decisions.

### "Up Next" Command Derivation

Per CONTEXT.md, the mapping is:

| Current Stage | Up Next Command |
|---------------|-----------------|
| MAP | `/new-project` |
| INIT | `/discuss-phase N` |
| DISCUSS | `/plan-phase N` |
| PLAN | `/execute-phase N` |
| EXECUTE | `/verify-work` |
| VERIFY | (none - phase complete) |

**Implementation location:** Swift computed property on `GSDState` extension or directly in `GSDStatusBanner`.

```swift
// Proposed computed property
var upNextCommand: String? {
    guard let stage = stage else { return nil }
    let phaseNum = phase ?? 1
    switch stage {
    case "Map": return "/new-project"
    case "Init": return "/discuss-phase \(phaseNum)"
    case "Discuss": return "/plan-phase \(phaseNum)"
    case "Plan": return "/execute-phase \(phaseNum)"
    case "Execute": return "/verify-work"
    case "Verify": return nil  // Phase complete
    default: return nil
    }
}
```

## Implementation Path

### Step 1: Add upNextCommand Computed Property

Location: `SessionState.swift` in `GSDState` extension

```swift
/// Command for advancing to next stage
var upNextCommand: String? {
    guard let stage = stage else { return nil }
    let phaseNum = phase ?? 1
    switch stage {
    case "Map": return "/new-project"
    case "Init": return "/discuss-phase \(phaseNum)"
    case "Discuss": return "/plan-phase \(phaseNum)"
    case "Plan": return "/execute-phase \(phaseNum)"
    case "Execute": return "/verify-work"
    case "Verify": return nil
    default: return nil
    }
}
```

### Step 2: Replace GSDStatusBanner

New layout per CONTEXT.md:

```swift
struct GSDStatusBanner: View {
    let gsd: SessionState.GSDState

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Line 1: Stage (ALL CAPS, colored)
            Text(gsd.stage?.uppercased() ?? "UNKNOWN")
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .foregroundColor(stageColor)

            // Line 2: Milestone (if available)
            if let milestone = gsd.milestone {
                Text("Milestone \(gsd.phase ?? 1): \(milestone.name)")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray)
                    .lineLimit(2)  // Wrap, don't truncate
            }

            // Line 3: Up next command (if applicable)
            if let upNext = gsd.upNextCommand {
                Text("up next: \"\(upNext)\"")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.7))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }

    private var stageColor: Color {
        switch gsd.stage {
        case "Map": return .purple
        case "Init": return .blue
        case "Discuss": return .cyan
        case "Plan": return .green
        case "Execute": return .orange
        case "Verify": return .mint
        default: return .gray
        }
    }
}
```

### Step 3: Verify Position in ControlPanelView

Current position (line 236-238) is correct:

```swift
// GSD stage banner (if GSD project)
if let gsd = stateWatcher.state.gsd {
    GSDStatusBanner(gsd: gsd)
}
```

This places it immediately after projectHeader, before the ScrollView - exactly where CONTEXT.md specifies ("top-left corner, first thing visible").

## Common Pitfalls

### Pitfall 1: Stage vs Status Confusion
**What goes wrong:** Using `gsd.status` string instead of `gsd.stage` for display
**How to avoid:** Always use `gsd.stage` (the normalized enum value) not `gsd.status` (the raw string)

### Pitfall 2: Missing Milestone Data
**What goes wrong:** Crashing or empty display when `milestone` is nil
**How to avoid:** All fields are optional - use `if let` guards, show graceful fallback

### Pitfall 3: Hardcoded Phase Numbers
**What goes wrong:** Showing "Phase 1" when there's no phase data
**How to avoid:** Use `gsd.phase ?? 1` for fallback, but consider hiding milestone line entirely if no phase

### Pitfall 4: Color Accessibility
**What goes wrong:** Colors too similar or hard to distinguish
**How to avoid:** Use distinct hues (purple, blue, cyan, green, orange, mint) as specified

## Code Examples

### Example: Complete GSDStatusBanner Replacement

```swift
/// GSD (Get Shit Done) workflow status header
/// Displays: Stage (ALL CAPS), Milestone, Up Next command
struct GSDStatusBanner: View {
    let gsd: SessionState.GSDState

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Stage indicator (ALL CAPS, colored)
            Text(stageText)
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .foregroundColor(stageColor)

            // Milestone name (if available)
            if let milestoneLine = milestoneDisplay {
                Text(milestoneLine)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)  // Allow wrap
            }

            // Up next command
            if let upNext = gsd.upNextCommand {
                Text("up next: \"\(upNext)\"")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.6))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private var stageText: String {
        gsd.stage?.uppercased() ?? "UNKNOWN"
    }

    private var milestoneDisplay: String? {
        guard let milestone = gsd.milestone else { return nil }
        let phaseNum = gsd.phase ?? 1
        return "Milestone \(phaseNum): \(milestone.name)"
    }

    private var stageColor: Color {
        switch gsd.stage {
        case "Map": return Color(red: 0.6, green: 0.4, blue: 0.8)      // Muted purple
        case "Init": return Color(red: 0.4, green: 0.5, blue: 0.8)    // Muted blue
        case "Discuss": return Color(red: 0.4, green: 0.7, blue: 0.8) // Muted cyan
        case "Plan": return Color(red: 0.4, green: 0.7, blue: 0.5)    // Muted green
        case "Execute": return Color(red: 0.9, green: 0.6, blue: 0.3) // Muted orange
        case "Verify": return Color(red: 0.5, green: 0.8, blue: 0.7)  // Muted mint
        default: return .gray
        }
    }
}
```

### Example: upNextCommand Computed Property

```swift
extension SessionState.GSDState {
    /// The GSD command to advance to the next stage
    var upNextCommand: String? {
        guard let stage = stage else { return nil }
        let n = phase ?? 1

        switch stage {
        case "Map": return "/new-project"
        case "Init": return "/discuss-phase \(n)"
        case "Discuss": return "/plan-phase \(n)"
        case "Plan": return "/execute-phase \(n)"
        case "Execute": return "/verify-work"
        case "Verify": return nil  // Phase complete, no next command
        default: return nil
        }
    }
}
```

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Stage color mapping | Hard-coded RGB values | Named Color extension | Consistency, maintainability |
| Text wrapping | Manual string truncation | SwiftUI `.lineLimit(2)` + `fixedSize` | Native behavior handles edge cases |

## Open Questions

1. **Milestone vs Phase terminology**
   - CONTEXT.md uses "Milestone 1: GSD Integration" format
   - Current PROJECT.md parsing extracts from "What This Is" section
   - This may not align - need to verify what milestone.name actually contains
   - **Recommendation:** Check actual milestone data from daemon, adjust format as needed

2. **Empty state display**
   - When `gsd.stage` is nil but `gsd` object exists (parse error case)
   - Should show "UNKNOWN" stage or hide banner entirely?
   - **Recommendation:** Show "UNKNOWN" with gray color, as parseError should surface issues

## Sources

### Primary (HIGH confidence)
- `macos/Sources/Terminaut/SessionState.swift` - Swift GSDState definition
- `macos/Sources/Terminaut/TerminautRootView.swift` - Current GSDStatusBanner implementation
- `daemon/src/enricher.ts` - Stage detection logic
- `daemon/src/types.ts` - TypeScript GSDState interface

### Secondary (HIGH confidence)
- `.planning/phases/02-gsd-status-header/02-CONTEXT.md` - User decisions for this phase
- `.planning/phases/01-gsd-data-pipeline/01-VERIFICATION.md` - Phase 1 completion evidence

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - using existing SwiftUI patterns from codebase
- Architecture: HIGH - building on verified Phase 1 infrastructure
- Pitfalls: HIGH - based on actual code review

**Research date:** 2026-01-19
**Valid until:** 30 days (stable SwiftUI patterns)
