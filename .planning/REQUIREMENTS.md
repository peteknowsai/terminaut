# Requirements: Terminaut GSD Integration

**Defined:** 2025-01-19
**Core Value:** See where you are in a project without deciphering abstract numbers like "Phase 1 of 4, Plan 2 of 3"

## v1 Requirements

### Data Pipeline

- [ ] **DATA-01**: GSD state read from `.planning/` files (STATE.md, ROADMAP.md, phase directories)
- [ ] **DATA-02**: terminaut-daemon enriches GSD state and pushes via WebSocket
- [ ] **DATA-03**: Haiku-generated plan summaries via Claude Code hooks
- [ ] **DATA-04**: Diff-based updates (only push changed fields)

### Status Display

- [ ] **STAT-01**: Stage indicator showing Map, Init, Discuss, Plan, Execute, Verify
- [ ] **STAT-02**: Stage maps to actual GSD command running (map-codebase->Map, new-project->Init, discuss-phase->Discuss, plan-phase->Plan, execute-phase->Execute, verify-work->Verify)
- [ ] **STAT-03**: Milestone name and description displayed at top of panel
- [ ] **STAT-04**: All phases listed with status indicators (checkmark complete, diamond current, circle pending)
- [ ] **STAT-05**: Current phase expanded to show its plans
- [ ] **STAT-06**: Progress bar showing overall completion
- [ ] **STAT-07**: Time since last activity indicator

### Todos

- [ ] **TODO-01**: GSD todos displayed from `.planning/todos/pending/`
- [ ] **TODO-02**: Claude Code native todos displayed from session state
- [ ] **TODO-03**: Clear visual distinction between GSD and native todo sources

### Empty/Error States

- [ ] **EMPT-01**: "No GSD project" state when `.planning/` doesn't exist
- [ ] **EMPT-02**: Daemon connection status indicator (connected/disconnected/reconnecting)

### Flip Screen Dashboard

- [ ] **FLIP-01**: Full-screen view accessible via controller/keyboard shortcut
- [ ] **FLIP-02**: Project snapshot (name, core value, current position)
- [ ] **FLIP-03**: Full roadmap view with all phases expanded
- [ ] **FLIP-04**: Current phase detail (plans, status, summaries)
- [ ] **FLIP-05**: Velocity metrics (plans completed, average duration)
- [ ] **FLIP-06**: Research highlights (key findings from `.planning/research/`)
- [ ] **FLIP-07**: Requirements coverage (how many requirements mapped/complete)
- [ ] **FLIP-08**: Blockers and pending decisions from STATE.md
- [ ] **FLIP-09**: Pending todos (both GSD and native)
- [ ] **FLIP-10**: Verification status (UAT results)

## v2 Requirements

### Interactive Features

- **INTER-01**: Click todo to mark complete
- **INTER-02**: Click phase to expand/collapse
- **INTER-03**: Click plan to view details
- **INTER-04**: Controller navigation within panels

### Advanced Display

- **ADV-01**: Blocker highlights with severity
- **ADV-02**: Decision history timeline
- **ADV-03**: Research deep-links to source files

## Out of Scope

| Feature | Reason |
|---------|--------|
| Modifying GSD file structure | Display only, use files as-is |
| Creating new GSD workflows | Only display what exists |
| Interactive todo completion | Display only for v1, interaction later |
| Multi-monitor layouts | MacBook Pro 16" fullscreen only |
| Real-time file watching in Swift | Daemon handles all file watching |

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| DATA-01 | Phase 1 | Complete |
| DATA-02 | Phase 1 | Complete |
| DATA-03 | Phase 5 | Dropped (plan names already LLM-generated) |
| DATA-04 | Phase 1 | Complete |
| STAT-01 | Phase 2 | Complete |
| STAT-02 | Phase 2 | Complete |
| STAT-03 | Phase 2 | Complete |
| STAT-04 | Phase 3 | Complete |
| STAT-05 | Phase 3 | Complete |
| STAT-06 | Phase 3 | Complete |
| STAT-07 | Phase 3 | Skipped (user opted out) |
| TODO-01 | Phase 4 | Complete |
| TODO-02 | Phase 4 | Skipped (user opted out) |
| TODO-03 | Phase 4 | Skipped (user opted out) |
| EMPT-01 | Phase 3 | Complete |
| EMPT-02 | Phase 5 | Complete |
| FLIP-01 | Phase 6 | Complete |
| FLIP-02 | Phase 6 | Complete |
| FLIP-03 | Phase 6 | Complete |
| FLIP-04 | Phase 6 | Complete |
| FLIP-05 | Phase 7 | Skipped (user opted for milestones column instead) |
| FLIP-06 | Phase 7 | Skipped (user opted for milestones column instead) |
| FLIP-07 | Phase 7 | Skipped (user opted for milestones column instead) |
| FLIP-08 | Phase 8 | Skipped (Phase 8 removed — flip screen complete as-is) |
| FLIP-09 | Phase 8 | Skipped (Phase 8 removed — flip screen complete as-is) |
| FLIP-10 | Phase 8 | Skipped (Phase 8 removed — flip screen complete as-is) |

**Coverage:**
- v1 requirements: 26 total
- Mapped to phases: 26
- Unmapped: 0

---
*Requirements defined: 2025-01-19*
*Last updated: 2026-01-20 after Phase 7 completion*
