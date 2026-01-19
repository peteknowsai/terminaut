# Roadmap: Terminaut GSD Integration

## Overview

This roadmap delivers GSD workflow visibility in Terminaut's control panel. Starting with a data pipeline to flow GSD state from `.planning/` files through the daemon to SwiftUI, we progressively build the status panel (stage indicator, phase hierarchy, todos), add reliability and polish (Haiku summaries, daemon health), and culminate with a full-screen flip dashboard showing the complete project picture. Each phase delivers observable value: by Phase 3, users see their GSD progress at a glance; by Phase 8, they have deep-dive access to everything.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [x] **Phase 1: GSD Data Pipeline** - Establish end-to-end data flow from `.planning/` to SwiftUI
- [ ] **Phase 2: GSD Status Header** - Display stage indicator and milestone info at panel top
- [ ] **Phase 3: Phase Hierarchy Display** - Show all phases with status and expandable current phase
- [ ] **Phase 4: Todos Integration** - Display both GSD and Claude Code native todos
- [ ] **Phase 5: Summaries & Reliability** - Add Haiku plan summaries and daemon health monitoring
- [ ] **Phase 6: Flip Screen Foundation** - Full-screen dashboard with core project views
- [ ] **Phase 7: Flip Screen Metrics** - Add velocity, research, and requirements coverage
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
**Plans**: TBD

Plans:
- [ ] 02-01: Create GSD status header component with stage indicator
- [ ] 02-02: Implement stage mapping from GSD commands to display names

### Phase 3: Phase Hierarchy Display
**Goal**: Users see all phases at a glance with current phase expanded
**Depends on**: Phase 2
**Requirements**: STAT-04, STAT-05, STAT-06, STAT-07, EMPT-01
**Success Criteria** (what must be TRUE):
  1. All phases listed with status indicators (checkmark=complete, diamond=current, circle=pending)
  2. Current phase auto-expanded showing its plans
  3. Progress bar shows overall completion percentage
  4. "Last activity" timestamp visible
  5. "No GSD project" message when `.planning/` doesn't exist
**Plans**: TBD

Plans:
- [ ] 03-01: Build phase list component with status icons
- [ ] 03-02: Implement expandable current phase with plan listing
- [ ] 03-03: Add progress bar and last activity indicator
- [ ] 03-04: Handle empty/no-project state gracefully

### Phase 4: Todos Integration
**Goal**: Users see both GSD and native todos in one place with clear distinction
**Depends on**: Phase 3
**Requirements**: TODO-01, TODO-02, TODO-03
**Success Criteria** (what must be TRUE):
  1. GSD todos from `.planning/todos/pending/` displayed
  2. Claude Code native todos from session state displayed
  3. Visual distinction between GSD and native todos (labels or icons)
**Plans**: TBD

Plans:
- [ ] 04-01: Extend daemon to read GSD todos directory
- [ ] 04-02: Build todos panel with source distinction

### Phase 5: Summaries & Reliability
**Goal**: Plan summaries help users understand plans; daemon failures are visible
**Depends on**: Phase 4
**Requirements**: DATA-03, EMPT-02
**Success Criteria** (what must be TRUE):
  1. Haiku-generated summaries appear for plans (via Claude Code hooks)
  2. Daemon connection status indicator visible (connected/disconnected/reconnecting)
  3. User knows when daemon is not responding
**Plans**: TBD

Plans:
- [ ] 05-01: Implement Haiku summary generation via hooks
- [ ] 05-02: Add daemon health check and connection status indicator

### Phase 6: Flip Screen Foundation
**Goal**: Users can access full-screen GSD dashboard with core views
**Depends on**: Phase 5
**Requirements**: FLIP-01, FLIP-02, FLIP-03, FLIP-04
**Success Criteria** (what must be TRUE):
  1. Flip screen accessible via controller button and keyboard shortcut
  2. Project snapshot visible (name, core value, current position)
  3. Full roadmap view shows all phases expanded
  4. Current phase detail shows all plans with status and summaries
**Plans**: TBD

Plans:
- [ ] 06-01: Create flip screen container and navigation
- [ ] 06-02: Build project snapshot component
- [ ] 06-03: Build full roadmap view with all phases expanded
- [ ] 06-04: Build current phase detail view

### Phase 7: Flip Screen Metrics
**Goal**: Users see project velocity and coverage metrics
**Depends on**: Phase 6
**Requirements**: FLIP-05, FLIP-06, FLIP-07
**Success Criteria** (what must be TRUE):
  1. Velocity metrics visible (plans completed, average duration)
  2. Research highlights from `.planning/research/` displayed
  3. Requirements coverage shown (how many mapped, how many complete)
**Plans**: TBD

Plans:
- [ ] 07-01: Build velocity metrics component
- [ ] 07-02: Build research highlights component
- [ ] 07-03: Build requirements coverage component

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
| 1. GSD Data Pipeline | 3/3 | ✓ Complete | 2026-01-19 |
| 2. GSD Status Header | 0/2 | Not started | - |
| 3. Phase Hierarchy Display | 0/4 | Not started | - |
| 4. Todos Integration | 0/2 | Not started | - |
| 5. Summaries & Reliability | 0/2 | Not started | - |
| 6. Flip Screen Foundation | 0/4 | Not started | - |
| 7. Flip Screen Metrics | 0/3 | Not started | - |
| 8. Flip Screen Status | 0/3 | Not started | - |
