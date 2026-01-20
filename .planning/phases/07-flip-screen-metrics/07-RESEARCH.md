# Phase 7: Flip Screen Metrics - Research

**Researched:** 2026-01-20
**Domain:** Milestones column for flip screen, GSD milestone data structures
**Confidence:** HIGH

## Summary

This phase adds a Milestones column to the flip screen. Per CONTEXT.md, the user explicitly declined velocity metrics (FLIP-05), research highlights (FLIP-06), and requirements coverage (FLIP-07). Instead, the phase delivers a single new column showing project milestones.

The implementation inserts a MilestonesColumn between the existing ProjectSnapshotColumn and RoadmapColumn, shifting existing columns right. GSD milestones are defined in ROADMAP.md's `## Milestones` section (post-v1.0 projects) or implicitly as the single "current milestone" from PROJECT.md (pre-v1.0 projects).

**Primary recommendation:** Create MilestonesColumn following RoadmapColumn patterns. Extend daemon to parse milestone list from ROADMAP.md. Update FlipScreenView to insert new column and shift existing columns.

## Standard Stack

The established libraries/tools for this domain:

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| SwiftUI | Built-in | UI framework | Existing pattern in all flip screen columns |
| Foundation | Built-in | Data parsing | File reading, string matching |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Combine | Built-in | Reactive updates | SessionStateWatcher pushes milestone updates |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Parse ROADMAP.md | Parse MILESTONES.md | MILESTONES.md only contains completed milestones, not planned ones |
| Daemon parsing | Swift-side parsing | Daemon already parses ROADMAP.md for phases; add milestone parsing there for consistency |

**Installation:** None required - all built-in frameworks already in use.

## Architecture Patterns

### Recommended Project Structure
```
macos/Sources/Terminaut/FlipScreen/
├── FlipScreenView.swift          # MODIFY: Insert MilestonesColumn, shift columns
├── ProjectSnapshotColumn.swift   # Unchanged (Column 1)
├── MilestonesColumn.swift        # NEW (Column 2)
├── RoadmapColumn.swift           # Unchanged (now Column 3)
├── PhaseDetailColumn.swift       # Unchanged (now Column 4)
└── [Column 5 empty]

daemon/src/
├── types.ts                      # ADD: MilestoneInfo interface
└── enricher.ts                   # ADD: parseMilestones() function
```

### Pattern 1: Milestone Data Structure
**What:** Define MilestoneInfo type matching GSD ROADMAP.md format
**When to use:** Parsing and displaying milestones
**Example:**
```typescript
// Source: GSD templates/roadmap.md milestone-grouped format
interface MilestoneInfo {
  version: string;      // "v1.0", "v1.1", "v2.0"
  name: string;         // "MVP", "Security & Polish"
  status: "complete" | "current" | "planned";
  phaseRange: string;   // "1-4", "5-6"
  shippedAt?: string;   // "2026-01-15" (for complete milestones)
}
```

### Pattern 2: Milestone Parsing from ROADMAP.md
**What:** Extract milestones from ROADMAP.md `## Milestones` section
**When to use:** In daemon enricher.ts alongside existing parseRoadmap()
**Example:**
```typescript
// Source: GSD templates/roadmap.md milestone section format
// Parse lines like:
// - ✅ **v1.0 MVP** - Phases 1-4 (shipped 2026-01-15)
// - 🚧 **v1.1 Polish** - Phases 5-6 (in progress)
// - 📋 **v2.0 Mobile** - Phases 7-10 (planned)

async function parseMilestones(cwd: string): Promise<MilestoneInfo[]> {
  const roadmapFile = join(cwd, ".planning", "ROADMAP.md");
  const content = await readFile(roadmapFile, "utf-8");

  const milestones: MilestoneInfo[] = [];

  // Match milestone lines: - [emoji] **vX.Y Name** - Phases X-Y (status)
  const milestoneRegex = /- (✅|🚧|📋) \*\*([^\*]+)\*\* - Phases (\d+-\d+)(?: \(([^)]+)\))?/g;
  let match;

  while ((match = milestoneRegex.exec(content)) !== null) {
    const emoji = match[1];
    const fullName = match[2].trim();  // "v1.0 MVP"
    const phaseRange = match[3];
    const statusText = match[4] || "";

    // Extract version and name
    const versionMatch = fullName.match(/^(v\d+\.\d+)\s+(.+)$/);
    const version = versionMatch?.[1] || fullName;
    const name = versionMatch?.[2] || "";

    // Determine status from emoji
    const status = emoji === "✅" ? "complete"
                 : emoji === "🚧" ? "current"
                 : "planned";

    // Extract shipped date if present
    const shippedMatch = statusText.match(/shipped (\d{4}-\d{2}-\d{2})/);

    milestones.push({
      version,
      name,
      status,
      phaseRange,
      shippedAt: shippedMatch?.[1],
    });
  }

  return milestones;
}
```

### Pattern 3: Fallback for Pre-v1.0 Projects
**What:** Show single current milestone from PROJECT.md when no Milestones section exists
**When to use:** Projects that haven't shipped v1.0 yet
**Example:**
```typescript
// Source: Existing parseMilestone() in enricher.ts
// If parseMilestones() returns empty, use existing milestone as single entry
if (milestones.length === 0 && gsd.milestone) {
  gsd.milestones = [{
    version: "v1.0",
    name: gsd.milestone.name,
    status: "current",
    phaseRange: `1-${gsd.totalPhases || "?"}`,
  }];
} else {
  gsd.milestones = milestones;
}
```

### Pattern 4: MilestonesColumn Following RoadmapColumn Pattern
**What:** SwiftUI column component with list of milestone cards
**When to use:** Displaying milestones in flip screen
**Example:**
```swift
// Source: Adapted from RoadmapColumn.swift pattern
struct MilestonesColumn: View {
    let milestones: [SessionState.GSDState.MilestoneInfo]?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MILESTONES")
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            if let milestones = milestones, !milestones.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(milestones) { milestone in
                            MilestoneCard(milestone: milestone)
                        }
                    }
                }
            } else {
                Text("No milestones defined")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.5))
                    .italic()
            }

            Spacer()
        }
        .padding(12)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}
```

### Anti-Patterns to Avoid
- **Parsing MILESTONES.md:** Only contains completed milestones, not planned ones
- **Creating duplicate state watchers:** Use existing SessionStateWatcher data flow
- **Different styling from other columns:** Follow RoadmapColumn visual patterns exactly
- **Skipping empty state:** Column must handle empty/single milestone cases gracefully

## Don't Hand-Roll

Problems that look simple but have existing solutions:

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Milestone status colors | New color scheme | PhaseCard indicator colors | Consistency: green (complete), orange (current), gray (planned) |
| Status indicators | Custom symbols | Unicode chars from PhaseCard | Checkmark, diamond, circle already used |
| Column layout | New grid system | Existing 6-unit grid | Just insert column, shift indices |
| Data flow | New watcher | SessionStateWatcher | Already provides GSD state |

**Key insight:** This phase is primarily a column insertion + daemon parsing enhancement. Follow existing patterns exactly.

## Common Pitfalls

### Pitfall 1: Forgetting to Shift Column Indices
**What goes wrong:** New column overlaps or replaces existing column
**Why it happens:** FlipScreenView currently has columns 1-5 with specific content
**How to avoid:** Update comments and verify column positions after insertion
**Warning signs:** RoadmapColumn or PhaseDetailColumn missing from view

### Pitfall 2: No Milestones Section in Pre-v1.0 Projects
**What goes wrong:** Empty milestones array when project hasn't shipped v1.0
**Why it happens:** GSD only adds Milestones section to ROADMAP.md after first milestone ships
**How to avoid:** Fallback to single "current" milestone from existing gsd.milestone
**Warning signs:** Empty column in most Terminaut development sessions

### Pitfall 3: Regex Mismatch on Milestone Format
**What goes wrong:** Milestones not parsed from ROADMAP.md
**Why it happens:** GSD format uses Unicode emoji (checkmark, construction, clipboard)
**How to avoid:** Test regex against actual GSD ROADMAP.md examples; handle variations
**Warning signs:** Empty milestones array despite ROADMAP.md having Milestones section

### Pitfall 4: Missing MilestoneInfo Identifiable Conformance
**What goes wrong:** SwiftUI ForEach errors
**Why it happens:** New MilestoneInfo type needs Identifiable for ForEach
**How to avoid:** Add Identifiable conformance with version as id
**Warning signs:** "Type does not conform to Identifiable" compiler error

## Code Examples

Verified patterns from existing codebase:

### Swift MilestoneInfo Type
```swift
// Source: Adapted from SessionState.GSDState.PhaseInfo pattern
struct MilestoneInfo: Codable, Identifiable {
    var id: String { version }
    let version: String       // "v1.0"
    let name: String          // "MVP"
    let status: String        // "complete" | "current" | "planned"
    let phaseRange: String    // "1-4"
    let shippedAt: String?    // "2026-01-15"

    var isComplete: Bool { status == "complete" }
    var isCurrent: Bool { status == "current" }
    var isPlanned: Bool { status == "planned" }
}
```

### MilestoneCard Component
```swift
// Source: Adapted from PhaseCard in RoadmapColumn.swift
private struct MilestoneCard: View {
    let milestone: SessionState.GSDState.MilestoneInfo

    var body: some View {
        HStack(spacing: 8) {
            // Status indicator
            Text(statusIndicator)
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(indicatorColor)

            // Version + name
            VStack(alignment: .leading, spacing: 2) {
                Text(milestone.version)
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(.white)

                if !milestone.name.isEmpty {
                    Text(milestone.name)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.gray)
                }
            }

            Spacer()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(borderColor, lineWidth: milestone.isCurrent ? 2 : 1)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(backgroundColor)
                )
        )
    }

    private var statusIndicator: String {
        if milestone.isComplete { return "\u{2713}" }  // Checkmark
        if milestone.isCurrent { return "\u{25C6}" }   // Diamond
        return "\u{25CB}"  // Circle
    }

    private var indicatorColor: Color {
        if milestone.isComplete { return Color(red: 0.4, green: 0.7, blue: 0.5) }
        if milestone.isCurrent { return Color(red: 0.9, green: 0.6, blue: 0.3) }
        return .gray
    }

    private var borderColor: Color {
        milestone.isCurrent
            ? Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.8)
            : Color.gray.opacity(0.3)
    }

    private var backgroundColor: Color {
        milestone.isCurrent
            ? Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.1)
            : Color.clear
    }
}
```

### FlipScreenView Column Update
```swift
// Source: Existing FlipScreenView.swift pattern
HStack(alignment: .top, spacing: 16) {
    // Column 1: Project snapshot (double-width)
    ProjectSnapshotColumn(gsd: state.gsd, projectName: state.projectName)
        .frame(width: unitWidth * 2)

    // Column 2: Milestones (NEW)
    MilestonesColumn(milestones: state.gsd?.milestones)
        .frame(width: unitWidth)

    // Column 3: Roadmap (was Column 2)
    RoadmapColumn(phases: state.gsd?.phases, currentPhase: state.gsd?.phase)
        .frame(width: unitWidth)

    // Column 4: Current phase detail (was Column 3)
    PhaseDetailColumn(currentPhaseInfo: currentPhaseInfo, currentPlan: state.gsd?.plan)
        .frame(width: unitWidth)

    // Column 5: Empty (Phase 8 - Status)
    Color.clear
        .frame(width: unitWidth)
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Single milestone | Multiple milestones list | This phase | Supports post-v1.0 projects |
| Milestone from PROJECT.md | Milestones from ROADMAP.md | This phase | Richer milestone data |

**Deprecated/outdated:**
- N/A - this is new functionality

## Open Questions

Things that couldn't be fully resolved:

1. **Phase Range Display**
   - What we know: GSD stores phase ranges like "1-4" in milestone format
   - What's unclear: Whether to display phase range in UI
   - Recommendation: Claude's discretion per CONTEXT.md - start with version + name only, add phase range if space allows

2. **Shipped Date Display**
   - What we know: Complete milestones have shippedAt date
   - What's unclear: Whether to show date in compact column
   - Recommendation: Omit for now - space is limited

3. **Empty State Message**
   - What we know: CONTEXT.md mentions "Empty state if only one milestone exists"
   - What's unclear: Should single milestone show differently than multi-milestone list?
   - Recommendation: Show single milestone normally; only use empty state when truly no milestones

## Sources

### Primary (HIGH confidence)
- `/Users/pete/.claude/get-shit-done/templates/roadmap.md` - Milestone format specification
- `/Users/pete/.claude/get-shit-done/templates/milestone.md` - Completed milestone format
- `/Users/pete/Projects/terminaut-ghostty/macos/Sources/Terminaut/FlipScreen/RoadmapColumn.swift` - Column component pattern
- `/Users/pete/Projects/terminaut-ghostty/daemon/src/enricher.ts` - Existing GSD parsing patterns
- `/Users/pete/Projects/terminaut-ghostty/daemon/src/types.ts` - Type definitions

### Secondary (MEDIUM confidence)
- `/Users/pete/Projects/terminaut-ghostty/.planning/phases/06-flip-screen-foundation/06-RESEARCH.md` - Grid layout patterns

### Tertiary (LOW confidence)
- None - all findings verified against authoritative sources

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - Extends existing patterns directly
- Architecture: HIGH - Clear data flow and component structure
- Pitfalls: HIGH - Identified from existing code behavior and GSD format analysis

**Research date:** 2026-01-20
**Valid until:** 2026-02-20 (30 days - stable domain, existing codebase patterns)
