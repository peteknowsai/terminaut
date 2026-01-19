# Terminaut GSD Integration

## What This Is

Integrate GSD (Get Shit Done) workflow visibility into Terminaut's control panel. The right panel shows project progress in a way that makes sense at a glance — milestone, phases, plans — without the confusing terminology. A flip-screen view provides full GSD dashboard access when you need the complete picture.

## Core Value

See where you are in a project without deciphering abstract numbers like "Phase 1 of 4, Plan 2 of 3".

## Requirements

### Validated

(None yet — ship to validate)

### Active

- [ ] Right panel shows accurate GSD stage (Questioning, Researching, Planning, Executing, Verifying)
- [ ] Right panel displays milestone with description at top
- [ ] Right panel shows all phases with status indicators (✓ ◆ ○)
- [ ] Current phase expanded to show its plans with Haiku-generated summaries
- [ ] Non-current phases collapsed (expandable)
- [ ] Both GSD todos and Claude Code native todos displayed
- [ ] Empty/no-project state when GSD isn't active
- [ ] Flip-screen full GSD dashboard accessible via controller/keyboard
- [ ] Flip screen shows: project snapshot, full roadmap, current phase detail, velocity metrics, research highlights, requirements coverage, blockers, pending todos, recent decisions, verification status

### Out of Scope

- Modifying GSD itself — use existing file structure as-is
- Creating new GSD workflows — only display what exists
- Desktop/multi-monitor layouts — MacBook Pro 16" fullscreen only

## Context

**Terminaut** is a Ghostty fork transforming MacBook Pro 16" into a dedicated Claude Code appliance with game controller navigation.

**GSD** stores project state in `.planning/` with files like:
- `PROJECT.md`, `STATE.md`, `ROADMAP.md`, `REQUIREMENTS.md`
- `phases/XX-name/` containing CONTEXT, PLAN, SUMMARY, VERIFICATION files
- `research/` with STACK, FEATURES, ARCHITECTURE, PITFALLS
- `todos/pending/` for captured ideas

**Current problem**: The control panel shows "GSD-executing" and "Phase 1 of 4, Plan 2 of 3" which is meaningless without context. Users can't tell what phase 1 is, what plan 2 means, or whether "executing" is accurate.

**Data sources**:
- GSD state from `.planning/` files (parsed by terminaut-daemon)
- Claude Code native todos from statusline/session state
- Plan summaries generated via Haiku through Claude Code hooks

## Constraints

- **Display**: Use GSD files as-is, no modifications to GSD
- **Summaries**: Generate plan summaries with Haiku via hooks, not first-line extraction
- **Layout**: Right panel compact view + flip screen full dashboard
- **Terminology**: Simple stage names (Questioning, Executing) without "GSD-" prefix

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Show both GSD and native todos | See how they work together before deciding to merge | — Pending |
| Haiku for plan summaries | Stay AI-native, hooks integration | — Pending |
| Kitchen sink flip screen | Show everything, then trim what's not useful | — Pending |

---
*Last updated: 2025-01-19 after initialization*
