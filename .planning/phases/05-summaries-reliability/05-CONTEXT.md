# Phase 5: Summaries & Reliability - Context

**Gathered:** 2026-01-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Display daemon connection status so users know when the daemon isn't responding. Originally included Haiku plan summaries (DATA-03), but this requirement was dropped — plan names extracted from `<objective>` sections are already LLM-generated during planning, so re-summarizing with Haiku is redundant.

</domain>

<decisions>
## Implementation Decisions

### Scope Reduction
- DATA-03 (Haiku plan summaries) **dropped** — plan names are already LLM-written during /gsd:plan-phase
- Phase now focuses solely on daemon connection status (EMPT-02)

### Connection Status Display
- **Location:** Only visible when disconnected (hidden when healthy)
- **Format:** Subtle banner at top of control panel
- **States:** Binary — connected or disconnected (no "reconnecting" state)
- **Content:** Just status text, no action hints or help text
- Example: "Daemon disconnected"

### Claude's Discretion
- Exact banner styling (color, font, spacing)
- How to detect connection state (WebSocket events, health check, etc.)
- Reconnection logic timing/behavior

</decisions>

<specifics>
## Specific Ideas

- Keep it minimal — user doesn't need instructions on fixing it
- Terminal aesthetic consistent with other panels

</specifics>

<deferred>
## Deferred Ideas

- Haiku plan summaries — dropped, not deferred (redundant with existing plan names)

</deferred>

---

*Phase: 05-summaries-reliability*
*Context gathered: 2026-01-19*
