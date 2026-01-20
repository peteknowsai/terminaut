# Phase 6: Flip Screen Foundation - Context

**Gathered:** 2026-01-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Full-screen GSD dashboard accessible via controller. Shows project snapshot, full roadmap with all phases expanded, and current phase detail. This is the foundation — Phases 7-8 add metrics and status columns.

</domain>

<decisions>
## Implementation Decisions

### Access & Navigation
- **Trigger:** L2 hold shows flip screen, release returns to terminal (peek interaction)
- **Transition:** Instant switch, no animation
- **No keyboard shortcut** — controller-only for now
- **No hint/tooltip** — user knows L2 shows dashboard

### Layout Structure
- **Grid layout:** 5 columns total
- **Column widths:** First column double-width (for core value text), remaining 4 equal
- **Phase 6 content:** Project | Roadmap | Phase Detail | (empty) | (empty)
- **Empty columns:** Left empty, not placeholder — Phases 7-8 will fill them

### Project Snapshot (Column 1, double-width)
- **Content:** Rich — project name, core value (full text), phase X of Y, progress %, milestone name, description, stage indicator
- **Name style:** Compact with label ("Project: terminaut-ghostty")
- **Core value:** Full text, no truncation (column is double-width to accommodate)
- **Progress bar:** Same ASCII style as control panel [████░░░░░░] 50%

### Roadmap Display (Column 2)
- **Format:** Expanded cards, one per phase
- **Card content:** Phase number + name + goal (no plans count)
- **Completed phases:** Checkmark badge, normal styling (not dimmed)
- **Current phase:** Subtle highlight (brighter border or background)

### Current Phase Detail (Column 3)
- Claude determines content based on existing GSDPhasesPanel and plan data

### Claude's Discretion
- Current phase detail column content and layout
- Exact spacing and typography
- Card styling (borders, padding, shadows)
- How subtle highlight is implemented

</decisions>

<specifics>
## Specific Ideas

- L2 as "peek" interaction mirrors game controller conventions for temporary views
- 5-column grid anticipates Phases 7-8 adding Metrics and Status columns
- Reuse ASCII progress bar style from control panel for consistency

</specifics>

<deferred>
## Deferred Ideas

- Keyboard shortcut access — could add later if useful
- Metrics column (velocity, coverage) — Phase 7
- Status column (blockers, todos, verification) — Phase 8

</deferred>

---

*Phase: 06-flip-screen-foundation*
*Context gathered: 2026-01-19*
