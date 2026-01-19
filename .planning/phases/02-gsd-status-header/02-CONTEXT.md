# Phase 2: GSD Status Header - Context

**Gathered:** 2026-01-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Display the current GSD stage and milestone info at the top of Terminaut's control panel. Users see where they are in the GSD workflow and what milestone they're working on. Phase hierarchy and expanded phase details are separate phases.

</domain>

<decisions>
## Implementation Decisions

### Stage Indicator Style
- Text only, no icons or emojis (terminal aesthetic)
- ALL CAPS format: MAP, INIT, DISCUSS, PLAN, EXECUTE, VERIFY
- Current stage only (not showing all 6 stages)
- Subtle color coding per stage (different muted colors)
- Position: top-left corner, first thing visible

### Stage Mapping Behavior
- Show last stage when idle (no explicit "IDLE" state)
- Exact stage names: MAP, INIT, DISCUSS, PLAN, EXECUTE, VERIFY
- No visual distinction between active vs completed
- Show "up next" command with phase number below milestone:
  - MAP → `/new-project`
  - INIT → `/discuss-phase N`
  - DISCUSS → `/plan-phase N`
  - PLAN → `/execute-phase N`
  - EXECUTE → `/verify-work`
  - VERIFY → (phase complete)

### Milestone Display
- Name only in header (no description or progress in header)
- Full format: "Milestone 1: GSD Integration"
- Wrap to second line if name is long (no truncation)
- Dimmer/secondary styling — stage is prominent, milestone is supporting context

### Header Layout
- Stacking order: Stage > Milestone > Next command
- Compact: 3-4 lines maximum
- Separator: just spacing (no horizontal line)
- Example layout:
  ```
  PLAN
  Milestone 1: GSD Integration
  up next: "/execute-phase 2"
  ```

### Claude's Discretion
- Update timing (debounce for stage changes)
- Text alignment within header section
- Exact color choices per stage (within "subtle/muted" constraint)
- Spacing between elements

</decisions>

<specifics>
## Specific Ideas

- Terminal aesthetic throughout — "looks very terminal-like"
- What's inside the milestone matters more than seeing all stages
- The "up next" command is a reminder of what moves to the next stage

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 02-gsd-status-header*
*Context gathered: 2026-01-19*
