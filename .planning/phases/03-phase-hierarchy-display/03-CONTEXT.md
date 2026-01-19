# Phase 3: Phase Hierarchy Display - Context

**Gathered:** 2026-01-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Display all project phases in the control panel with status indicators. The current phase auto-expands to show its plans. Users see project progress at a glance without needing to dig into files. Interactive expand/collapse of other phases is a future capability.

</domain>

<decisions>
## Implementation Decisions

### Status Indicators
- ASCII-terminal style: ✓ complete, ◆ current, ○ pending
- Muted colors: green checkmark, orange diamond, gray circle
- Current phase row gets subtle background highlight (in addition to diamond icon)
- Plans within current phase do NOT have status indicators — just list names

### Phase List Layout
- Compact vertical list — all phases visible at once (smaller text/spacing if needed)
- Show phase number + name only (e.g., "1. GSD Data Pipeline")
- Only current phase auto-expands — no tap-to-expand other phases
- Completed phases are dimmed (lighter/grayer text)

### Plan Visibility
- Plans shown as indented list under current phase
- Plan name only (no plan IDs or numbers)
- Max 5 plans visible, then "+ N more" for overflow
- Current plan (in progress) displayed in bold

### Progress Display
- ASCII block progress bar style: ████░░░░░░ 25%
- Placed below the phase list (summary after detail)
- Show percentage next to bar
- No "last activity" timestamp

### Claude's Discretion
- Exact spacing and typography choices
- Color values for muted status colors
- Handling of very long phase names
- Animation/transition when plans expand

</decisions>

<specifics>
## Specific Ideas

- Terminal aesthetic throughout — consistent with Phase 2's ALL CAPS stage and monospace design
- The dimming of completed phases should focus attention on current and upcoming work
- Keep it compact enough that the full hierarchy fits without scrolling in typical projects (8-12 phases)

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 03-phase-hierarchy-display*
*Context gathered: 2026-01-19*
