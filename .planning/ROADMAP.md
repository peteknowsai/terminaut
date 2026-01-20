# Roadmap: Terminaut GSD Integration

## Overview

This roadmap delivers GSD workflow visibility in Terminaut's control panel. Starting with a data pipeline to flow GSD state from `.planning/` files through the daemon to SwiftUI, we progressively build the status panel (stage indicator, phase hierarchy, todos), add reliability and polish (Haiku summaries, daemon health), and culminate with a full-screen flip dashboard showing the complete project picture. Each phase delivers observable value: by Phase 3, users see their GSD progress at a glance; by Phase 8, they have deep-dive access to everything.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [x] **Phase 1: GSD Data Pipeline** - Establish end-to-end data flow from `.planning/` to SwiftUI
- [x] **Phase 2: GSD Status Header** - Display stage indicator and milestone info at panel top
- [x] **Phase 3: Phase Hierarchy Display** - Show all phases with status and expandable current phase
- [x] **Phase 4: Todos Integration** - Display GSD todos in control panel
- [x] **Phase 5: Summaries & Reliability** - Daemon connection status indicator
- [x] **Phase 6: Flip Screen Foundation** - Full-screen dashboard with core project views
- [x] **Phase 7: Flip Screen Metrics** - Add milestones column to flip screen
- [ ] **Phase 8: Flip Screen Status** - Add blockers, todos, and verification status

## Phase Details

### Phase 1: GSD Data Pipeline
**Goal**: GSD state flows from `.planning/` files through daemon to SwiftUI
**Depends on**: Nothing (first phase)
**Requirements**: DATA-01, DATA-02, DATA-04
**Success Criteria** (what must be TRUE):
  1. SessionState includes GSD fields (phase, plan, stage, milestone)
  2. Daemon reads and parses STATE.md, ROADMAP.md from `.planning/` directory
  3. SwiftUI receives GSD state updates via WebSocket when files change
  4. Only changed fields are pushed (diff-based updates working)
**Plans**: 3 plans

Plans:
- [x] 01-01-PLAN.md — Extend GSD schema & implement file parsers (TypeScript)
- [x] 01-02-PLAN.md — Add GSD file watcher for .planning/ directories
- [x] 01-03-PLAN.md — Update Swift SessionState & verify end-to-end flow

### Phase 2: GSD Status Header
**Goal**: Users see current GSD stage and milestone at top of control panel
**Depends on**: Phase 1
**Requirements**: STAT-01, STAT-02, STAT-03
**Success Criteria** (what must be TRUE):
  1. Stage indicator shows current stage (Map, Init, Discuss, Plan, Execute, Verify)
  2. Stage correctly reflects running GSD command (e.g., execute-phase shows "Execute")
  3. Milestone name and description visible at panel top
**Plans**: 1 plan

Plans:
- [x] 02-01-PLAN.md — Compact GSD status header with stage, milestone, and up-next command

### Phase 3: Phase Hierarchy Display
**Goal**: Users see all phases at a glance with current phase expanded
**Depends on**: Phase 2
**Requirements**: STAT-04, STAT-05, STAT-06, EMPT-01
**Success Criteria** (what must be TRUE):
  1. All phases listed with status indicators (checkmark=complete, diamond=current, circle=pending)
  2. Current phase auto-expanded showing its plans
  3. Progress bar shows overall completion percentage
  4. "No GSD project" message when `.planning/` doesn't exist
**Plans**: 2 plans

Plans:
- [x] 03-01-PLAN.md — Extend daemon to parse plan names from PLAN.md files
- [x] 03-02-PLAN.md — Build GSDPhasesPanel with phase list, status indicators, and progress bar

### Phase 4: Todos Integration
**Goal**: Users see GSD todos in control panel
**Depends on**: Phase 3
**Requirements**: TODO-01 (GSD todos displayed) — TODO-02 and TODO-03 dropped per user decision
**Success Criteria** (what must be TRUE):
  1. GSD todos from `.planning/todos/pending/` displayed in panel
  2. Title only per todo (ultra-minimal)
  3. Show all todos (no truncation)
**Plans**: 1 plan

Plans:
- [x] 04-01-PLAN.md — Parse GSD todos from .planning/todos/pending/ and display in TodosPanel

### Phase 5: Summaries & Reliability
**Goal**: Daemon failures are visible so users know when data is stale
**Depends on**: Phase 4
**Requirements**: EMPT-02 (DATA-03 dropped — plan names already LLM-generated)
**Success Criteria** (what must be TRUE):
  1. Daemon connection status indicator visible when disconnected
  2. User knows when daemon is not responding
**Plans**: 1 plan

Plans:
- [x] 05-01-PLAN.md — Add daemon connection status banner to control panel

### Phase 6: Flip Screen Foundation
**Goal**: Users can access full-screen GSD dashboard with core views
**Depends on**: Phase 5
**Requirements**: FLIP-01, FLIP-02, FLIP-03, FLIP-04
**Success Criteria** (what must be TRUE):
  1. Flip screen accessible via controller button (L2 hold)
  2. Project snapshot visible (name, core value, current position)
  3. Full roadmap view shows all phases expanded
  4. Current phase detail shows all plans with status
**Plans**: 3 plans

Plans:
- [x] 06-01-PLAN.md — L2 trigger tracking and flip screen container with 5-column grid
- [x] 06-02-PLAN.md — Project snapshot column (name, core value, progress, milestone, stage)
- [x] 06-03-PLAN.md — Roadmap column and phase detail column

### Phase 7: Flip Screen Metrics
**Goal**: Users see project milestones in flip screen dashboard
**Depends on**: Phase 6
**Requirements**: Milestones column (FLIP-05, FLIP-06, FLIP-07 declined per CONTEXT.md)
**Success Criteria** (what must be TRUE):
  1. Milestones column visible in flip screen (between project snapshot and roadmap)
  2. Each milestone shows version, name, and status indicator
  3. Current milestone highlighted with subtle orange styling
  4. Pre-v1.0 projects show single current milestone fallback
**Plans**: 2 plans

Plans:
- [x] 07-01-PLAN.md — Add milestone parsing to daemon and Swift types
- [x] 07-02-PLAN.md — Create MilestonesColumn UI and integrate into flip screen

### Phase 8: Flip Screen Status
**Goal**: Users see project health - blockers, todos, and verification status
**Depends on**: Phase 7
**Requirements**: FLIP-08, FLIP-09, FLIP-10
**Success Criteria** (what must be TRUE):
  1. Blockers and pending decisions from STATE.md visible
  2. Pending todos (both GSD and native) displayed
  3. Verification status (UAT results) shown
**Plans**: TBD

Plans:
- [ ] 08-01: Build blockers and decisions component
- [ ] 08-02: Build pending todos component
- [ ] 08-03: Build verification status component

## Progress

**Execution Order:**
Phases execute in numeric order: 1 -> 2 -> 3 -> 4 -> 5 -> 6 -> 7 -> 8

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. GSD Data Pipeline | 3/3 | Complete | 2026-01-19 |
| 2. GSD Status Header | 1/1 | Complete | 2026-01-19 |
| 3. Phase Hierarchy Display | 2/2 | Complete | 2026-01-19 |
| 4. Todos Integration | 1/1 | Complete | 2026-01-19 |
| 5. Summaries & Reliability | 1/1 | Complete | 2026-01-19 |
| 6. Flip Screen Foundation | 3/3 | Complete | 2026-01-20 |
| 7. Flip Screen Metrics | 2/2 | Complete | 2026-01-20 |
| 8. Flip Screen Status | 0/3 | Not started | - |
