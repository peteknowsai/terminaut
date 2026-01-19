# Phase 4: Todos Integration - Context

**Gathered:** 2026-01-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Display GSD todos from `.planning/todos/pending/` in the control panel. Native Claude Code todos are NOT displayed — user confirmed they're not being used. This simplifies the phase to a single todo source.

</domain>

<decisions>
## Implementation Decisions

### Scope Simplification
- GSD todos only — skip native Claude Code todos (TODO-02 requirement dropped per user decision)
- No visual distinction needed since there's only one source
- Requirements TODO-01 and TODO-03 effectively merge into "display GSD todos"

### Panel Display
- Panel title: "Todos" (not "GSD Todos" — keep it simple)
- Show title only per todo — ultra-minimal
- Show all todos — no truncation or overflow (unlike phase list)
- Maintain terminal aesthetic consistent with other panels

### Claude's Discretion
- Empty state message when no todos exist
- Exact typography and spacing
- How to parse todo titles from `.planning/todos/pending/` files

</decisions>

<specifics>
## Specific Ideas

- Keep it minimal like the phase list — title only, no metadata
- Consistent with the "see where you are" philosophy — todos tell you what's left to do

</specifics>

<deferred>
## Deferred Ideas

- Native Claude Code todos integration — removed from scope per user decision
- Interactive todo completion — out of scope for v1

</deferred>

---

*Phase: 04-todos-integration*
*Context gathered: 2026-01-19*
