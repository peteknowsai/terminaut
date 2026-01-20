# Phase 7: Flip Screen Metrics - Context

**Gathered:** 2026-01-20
**Status:** Ready for planning

<domain>
## Phase Boundary

Add a milestones column to the flip screen (column 2). The flip screen already has project snapshot (column 1, double-width), roadmap/phases (column 3), and current phase plans (column 4) from Phase 6. Column 5 remains empty.

**Note:** Original ROADMAP.md described velocity metrics, research highlights, and requirements coverage. User decided against these — wants milestones instead.

</domain>

<decisions>
## Implementation Decisions

### Milestones column (Column 2)
- Shows all milestones defined in the project
- Each milestone entry: name + status indicator (checkmark/diamond/circle)
- No description, no progress percentage — just name + status
- Support multiple milestones (parse from .planning/ files to determine structure)

### Column layout
- Column 1: Project snapshot (double-width) — already exists
- Column 2: Milestones — NEW
- Column 3: Roadmap/phases — already exists
- Column 4: Current phase plans — already exists
- Column 5: Empty for now

### Velocity/Research/Requirements
- Velocity metrics: NOT wanted — skip FLIP-05
- Research highlights: NOT wanted — skip FLIP-06
- Requirements coverage: NOT wanted — skip FLIP-07

### Claude's Discretion
- Milestone data parsing (determine structure from PROJECT.md or ROADMAP.md)
- How to indicate current milestone vs completed vs future
- Empty state if only one milestone exists

</decisions>

<specifics>
## Specific Ideas

- Milestones should follow the same visual pattern as phases column (name + status indicator)
- Status indicators: checkmark (complete), diamond (current), circle (pending)

</specifics>

<deferred>
## Deferred Ideas

- Velocity metrics — user explicitly declined
- Research highlights — user explicitly declined
- Requirements coverage — user explicitly declined, could add in Phase 8 or later

</deferred>

---

*Phase: 07-flip-screen-metrics*
*Context gathered: 2026-01-20*
