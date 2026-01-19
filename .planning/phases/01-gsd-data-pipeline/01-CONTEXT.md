# Phase 1: GSD Data Pipeline - Context

**Gathered:** 2025-01-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Establish end-to-end data flow from `.planning/` files through daemon to SwiftUI. This phase delivers the infrastructure — data flowing through the pipeline. UI display of this data is in later phases.

</domain>

<decisions>
## Implementation Decisions

### GSD State Schema
- Milestone info: name + description (from PROJECT.md "What This Is" section)
- Last activity: daemon formats as relative time ("5 minutes ago"), not raw timestamp
- Claude's discretion: phase representation structure (flat vs nested), whether to include computed progress values

### File Parsing Strategy
- Read core files only: STATE.md, ROADMAP.md, PROJECT.md
- Do NOT read phase directories, research/, or todos/ (those come in later phases)
- Surface parsing failures to UI — show "Failed to parse ROADMAP.md" in status, don't fail silently
- Claude's discretion: parsing method (regex vs markdown AST), handling of partial/incomplete .planning/ state

### Change Detection
- Use FSEvents file watcher to detect GSD file changes (not polling)
- Send full GSD state on every change (simpler than field-level diffs)
- Claude's discretion: debounce timing for rapid file changes

### Stage Detection Logic
- Stage mapping: map-codebase→Map, new-project→Init, discuss-phase→Discuss, plan-phase→Plan, execute-phase→Execute, verify-work→Verify
- new-project shows as "Init" throughout (no sub-stages for Questioning/Researching/Requirements)
- When idle (no GSD command running): show last known stage
- If detection fails: show "Unknown"
- Claude's discretion: method to detect which GSD command is running (statusline, STATE.md, file activity inference)

</decisions>

<specifics>
## Specific Ideas

No specific requirements — open to standard approaches for data pipeline implementation.

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope.

</deferred>

---

*Phase: 01-gsd-data-pipeline*
*Context gathered: 2025-01-19*
