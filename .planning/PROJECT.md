# Terminaut GSD Integration

## What This Is

Integrate GSD (Get Shit Done) workflow visibility into Terminaut's control panel. The right panel shows project progress in a way that makes sense at a glance — milestone, phases, plans — without the confusing terminology. A flip-screen view (L2 trigger hold) provides full GSD dashboard access with project snapshot, milestones, roadmap, and current phase detail.

## Core Value

See where you are in a project without deciphering abstract numbers like "Phase 1 of 4, Plan 2 of 3".

## Current State

**v1.0 Shipped:** 2026-01-20

- 8,688 lines of TypeScript + Swift
- 7 phases, 13 plans executed
- Control panel: stage indicator, milestone, phases with plans, todos, connection status
- Flip screen: 5-column dashboard (L2 hold) with project snapshot, milestones, roadmap, phase detail

## Requirements

### Validated

- ✓ GSD state read from .planning/ files — v1.0
- ✓ Daemon enriches and pushes via WebSocket — v1.0
- ✓ Diff-based updates (only push changed fields) — v1.0
- ✓ Stage indicator with color coding — v1.0
- ✓ Milestone name and description — v1.0
- ✓ Phases with status indicators (✓ ◆ ○) — v1.0
- ✓ Current phase expanded with plans — v1.0
- ✓ Progress bar showing completion — v1.0
- ✓ GSD todos displayed — v1.0
- ✓ Empty/no-project state — v1.0
- ✓ Daemon connection status banner — v1.0
- ✓ Flip screen via L2 trigger — v1.0
- ✓ Project snapshot (name, core value, position) — v1.0
- ✓ Full roadmap view — v1.0
- ✓ Current phase detail — v1.0
- ✓ Milestones column with status — v1.0

### Active

(None — milestone complete. Run `/gsd:new-milestone` to define next milestone.)

### Out of Scope

- Modifying GSD itself — use existing file structure as-is
- Creating new GSD workflows — only display what exists
- Desktop/multi-monitor layouts — MacBook Pro 16" fullscreen only
- Native Claude Code todos — display GSD todos only (user decision)
- Velocity/research/requirements metrics in flip screen — milestones column instead (user decision)
- Blockers/todos/verification in flip screen Column 5 — left empty (user decision)

## Context

**Terminaut** is a Ghostty fork transforming MacBook Pro 16" into a dedicated Claude Code appliance with game controller navigation.

**GSD** stores project state in `.planning/` with files like:
- `PROJECT.md`, `STATE.md`, `ROADMAP.md`, `REQUIREMENTS.md`
- `phases/XX-name/` containing CONTEXT, PLAN, SUMMARY, VERIFICATION files
- `research/` with STACK, FEATURES, ARCHITECTURE, PITFALLS
- `todos/pending/` for captured ideas

**Architecture:**
- terminaut-daemon (Bun WebSocket server on port 19876) watches .planning/ and enriches state
- Swift SessionStateWatcher receives WebSocket push and file fallback
- Control panel and flip screen consume SessionState.gsd for rendering

## Constraints

- **Display**: Use GSD files as-is, no modifications to GSD
- **Layout**: Right panel compact view + flip screen full dashboard
- **Terminology**: Simple stage names (Map, Init, Discuss, Plan, Execute, Verify)

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| GSD todos only, skip native | Simpler display, native todos not useful | ✓ Good |
| Milestones column over velocity/research | User preference during Phase 7 discussion | ✓ Good |
| Skip Phase 8 (Column 5 empty) | Flip screen complete with 4 columns | ✓ Good |
| Stage keyword matching | Simple, reliable detection | ✓ Good |
| No flip screen animation | Instant switch feels responsive | ✓ Good |
| L2 for flip screen, not Shift+Tab | Dedicated trigger, no conflict | ✓ Good |
| 5-column grid with 6-unit system | Flexible layout, double-width project column | ✓ Good |

---
*Last updated: 2026-01-20 after v1.0 milestone*
