# Feature Landscape: Developer Workflow Dashboard UI

**Domain:** Terminal app control panel displaying GSD workflow progress
**Researched:** 2026-01-19
**Confidence:** MEDIUM (verified with Linear, IntelliJ, VS Code; WebSearch for ecosystem patterns)

## Executive Summary

Developer workflow dashboards serve two primary purposes: **orientation** (where am I?) and **action** (what's next?). For a terminal sidebar showing GSD workflow, table stakes features focus on glanceable status and clear progress indicators, while differentiators come from intelligent summarization and context-aware navigation.

The critical insight from Linear, VS Code Agent Sessions, and tmux dashboards: **clarity beats completeness**. Users need to understand project state in 2-3 seconds without cognitive load. Everything else is secondary.

## Table Stakes

Features users expect. Missing these makes the dashboard feel incomplete or confusing.

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| **Current stage indicator** | Users need to know if they're questioning, planning, executing, etc. | Low | Stage name + color/icon. Linear uses status categories manually updated. |
| **Phase list with status** | Shows what's done, what's current, what's next | Low | ✓ complete, ◆ current, ○ pending. Standard pattern across project management tools. |
| **Current phase expanded** | Context for "what am I working on" | Medium | Show plans under current phase. VS Code uses collapsible sections in sidebar. |
| **Non-current phases collapsed** | Prevent information overload | Low | Expandable on demand. Universal pattern in tree views. |
| **Progress visualization** | Quick sense of "how far along" | Low | Linear-style status bar or % complete. Keep minimal. |
| **Milestone/goal visibility** | Anchors all work to outcome | Low | Top of panel, always visible. "What are we building?" |
| **Todo list** | Next concrete actions | Medium | Checkbox, description, source (GSD vs native). IntelliJ TODO pattern: filter by scope. |
| **Empty state** | When no GSD project active | Low | Don't show broken UI. "No project loaded" message. |

**Implementation priority:** These are foundational. Build in order listed.

**Accessibility note:** Status indicators MUST have 3+ elements (color + shape + text) per Carbon Design System. Don't rely on color alone.

## Differentiators

Features that elevate this beyond raw file reading. Not expected, but highly valued.

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| **Plan summaries (AI-generated)** | Understand plan without reading full PLAN.md | High | Use Haiku to generate 1-sentence summaries. VS Code Agent Sessions shows "session purpose" at top. |
| **Phase description on hover/expand** | Learn what phase does without context switching | Low | Tooltip or inline text from phase CONTEXT.md. |
| **Contextual todo grouping** | See todos organized by phase/plan | Medium | Linear groups by status. Could group GSD todos by phase, native by project. |
| **Velocity metrics** | "How fast are we moving?" | Medium | Plans/day, time per phase. VS Code Iteration Plan tracks velocity. |
| **Blocker highlights** | Surface critical issues immediately | Medium | Parse BLOCKERS from STATE.md or phase files. Red flag indicator. |
| **Recent decisions** | Quick access to "why did we decide X" | Low | Last 3-5 decisions from phase CONTEXT files. |
| **Full dashboard flip-screen** | Deep dive when glance isn't enough | High | Kitchen sink view: roadmap, metrics, research, requirements. Cmd+D toggle. |
| **Phase-specific context** | Show research/architecture relevant to current phase | Medium | Link to `.planning/research/` or phase CONTEXT. |
| **Smart collapse/expand** | Remember user preferences per project | Low | Persist which phases are expanded. Better DX. |
| **Keyboard/controller navigation** | Navigate without mouse | Medium | Arrow keys, A/B buttons. Critical for Terminaut's controller-first UX. |

**Implementation priority:** Start with plan summaries and blocker highlights (highest value). Add others based on user feedback.

**Why these differentiate:**
- **Plan summaries**: Solves "Plan 2 of 3" meaninglessness without reading files
- **Blocker highlights**: Proactive problem surfacing vs reactive file checking
- **Flip-screen**: Separates glanceable (sidebar) from deep-dive (fullscreen) workflows

## Anti-Features

Features that add clutter without value. Common mistakes in dashboard design.

| Anti-Feature | Why Avoid | What to Do Instead |
|--------------|-----------|-------------------|
| **Real-time file watching** | Terminal freeze during Claude Code activity | Use terminaut-daemon WebSocket push model. Daemon enriches data off-UI-thread. |
| **Inline file editing** | Scope creep - this is a viewer, not editor | Link to files, let Claude Code edit them. |
| **Nested todo hierarchy** | Visual complexity for minimal value | Flat list with grouping. IntelliJ uses tabs for filtering, not nested trees. |
| **Percentage everywhere** | "Phase 1: 40%, Plan 2: 60%, Milestone: 12%" is noise | One progress indicator at milestone level. Phase status uses icons (✓◆○). |
| **Activity feed / timeline** | Terminal sidebars are too narrow | Reserve for flip-screen full dashboard if valuable. |
| **Inline graphs/charts** | Cognitive load, limited space | Text-based metrics ("3 plans in 2h"). Graphs only in flip-screen. |
| **Auto-refresh indicators** | Spinner/pulse creates visual noise | Static refresh. Push updates via WebSocket, no loading states in compact panel. |
| **Notification badges** | "New todo!" badges add urgency without value | Todos are always visible. No need for badges. |
| **Duplicating git/PR panel** | GSD panel shouldn't repeat existing panels | Show GSD-specific state only. Git panel already handles VCS. |
| **Phase-level todos separately** | Splits todos across UI | Merge GSD todos into main todo panel with source indicator. |

**Design principle behind anti-features:** Sidebar is for **glanceable orientation**, flip-screen is for **detailed analysis**. Keep sidebar minimal.

## Feature Dependencies

```
Milestone visibility (no deps)
    ↓
Stage indicator (no deps)
    ↓
Phase list with status (no deps)
    ↓
Current phase expanded → Plan summaries (requires Haiku integration)
    ↓
Todo list → Contextual grouping (depends on todo list)
    ↓
Blocker highlights (depends on phase parsing)
    ↓
Flip-screen dashboard (depends on all compact features)
```

**Critical path:** Milestone → Stage → Phase list → Expanded phase → Plan summaries. Build in order.

**Parallel tracks:**
- Todo list can be built independently
- Blocker highlights can be added any time after phase parsing exists
- Flip-screen is post-MVP

## Data Source Architecture

Understanding where data comes from informs feature feasibility:

| Data | Source | How Obtained | Refresh Rate |
|------|--------|--------------|--------------|
| Stage (Questioning/Executing) | `.planning/STATE.md` | terminaut-daemon parses | WebSocket push on file change |
| Milestone name/description | `.planning/PROJECT.md` | terminaut-daemon parses | WebSocket push |
| Phase list | `.planning/phases/` directory | terminaut-daemon scans | WebSocket push |
| Phase status | `.planning/ROADMAP.md` | terminaut-daemon parses | WebSocket push |
| Plan summaries | Generated via Haiku | Claude Code hook calls Haiku on-demand | Cached, regenerated on plan change |
| GSD todos | `.planning/todos/pending/` | terminaut-daemon parses | WebSocket push |
| Native todos | Claude Code statusline | terminaut-sync.sh → daemon | WebSocket push |
| Velocity metrics | Derived from STATE.md history | terminaut-daemon calculates | On-demand or cached |
| Blockers | Phase CONTEXT files | terminaut-daemon parses | WebSocket push |

**Key insight:** Daemon does heavy lifting (file parsing, git enrichment). UI just renders pushed state. This prevents UI freezing.

## MVP Recommendation

For MVP, prioritize:

1. **Milestone display** (top of panel, always visible)
2. **Stage indicator** (Questioning, Researching, Planning, Executing, Verifying)
3. **Phase list with status** (✓ ◆ ○ icons, expandable current phase)
4. **Plan list under current phase** (names only, no summaries yet)
5. **Todo list** (merged GSD + native, checkbox + description)
6. **Empty state** (when no GSD project)

Defer to post-MVP:
- **Plan summaries**: High value but requires Haiku integration complexity
- **Flip-screen dashboard**: Complex, validate compact panel first
- **Blocker highlights**: Nice-to-have, not critical for orientation
- **Velocity metrics**: Interesting but not actionable for day-to-day work
- **Contextual grouping**: Can always improve todo organization later

**MVP validation questions:**
- Can users understand "where am I" in 3 seconds?
- Do users open files less often to check project status?
- Is the compact panel sufficient or do they need flip-screen?

## UI Layout Recommendations

Based on Linear's simplicity and VS Code's sidebar density:

### Compact Panel (Right 1/3 of screen)

```
┌─────────────────────────────┐
│ Terminaut GSD Integration   │ ← Milestone
│ Add GSD workflow visibility │
├─────────────────────────────┤
│ Stage: Executing            │ ← Stage indicator
├─────────────────────────────┤
│ ✓ Phase 1: Setup            │ ← Collapsed completed phase
│ ◆ Phase 2: GSD Integration  │ ← Expanded current phase
│   • Plan 1: Status banner   │   (Plans listed)
│   • Plan 2: Control panel ✓ │
│   • Plan 3: Flip dashboard  │
│ ○ Phase 3: Controller       │ ← Collapsed future phase
│ ○ Phase 4: Voice input      │
├─────────────────────────────┤
│ Todos (4)                   │ ← Merged todo list
│ □ Add phase list to panel   │
│ □ Parse ROADMAP.md          │
│ □ Style status indicators   │
│ □ Test empty state          │
└─────────────────────────────┘

Press Cmd+D for full dashboard
```

**Interaction:**
- Click phase to expand/collapse (if not current)
- Click plan to open PLAN.md in terminal
- Click todo to mark complete
- D-pad up/down navigates sections
- A button expands/activates

### Flip-Screen Dashboard (Fullscreen replacement)

Kitchen sink approach - show everything, trim what's not useful:

```
┌──────────────────────────────────────────────────────────────┐
│ Terminaut GSD Integration                                    │
│ Stage: Executing  │  Velocity: 2 plans/day  │  40% complete  │
├──────────────────────────────────────────────────────────────┤
│                                                               │
│ PHASES                        CURRENT PHASE: GSD Integration │
│ ✓ Phase 1: Setup              • Plan 1: Status banner ✓      │
│ ◆ Phase 2: GSD Integration     Summary: Add stage indicator │
│ ○ Phase 3: Controller          to control panel top          │
│ ○ Phase 4: Voice input                                       │
│                               • Plan 2: Control panel        │
│ BLOCKERS                       Summary: Parse .planning files│
│ None                           and display phase/plan list   │
│                                                               │
│ TODOS (4)                     • Plan 3: Flip dashboard       │
│ □ Add phase list               Summary: Full-screen detailed│
│ □ Parse ROADMAP                view of all GSD state         │
│ □ Style status                                               │
│ □ Test empty state            RESEARCH HIGHLIGHTS            │
│                               • Stack: Swift + Zig core      │
│ RECENT DECISIONS              • Pattern: WebSocket push      │
│ • Use Haiku for summaries     • Pitfall: File watching       │
│ • Show merged todos                                          │
│ • Kitchen sink flip view      REQUIREMENTS COVERAGE          │
│                               8 of 10 validated (80%)        │
└──────────────────────────────────────────────────────────────┘

Press Cmd+D to return to terminal
```

## Visual Design Patterns

Based on Carbon Design System and Linear:

### Status Indicator Requirements (Accessibility)

MUST have at least 3 of 4 elements:
1. **Color** (green/blue/gray)
2. **Shape** (✓ checkmark, ◆ diamond, ○ circle)
3. **Icon/Symbol** (as above)
4. **Text** (completed, current, pending)

**Why:** Color-blind users, high-contrast modes, readability

### Recommended Status Palette

| Status | Icon | Color | Text |
|--------|------|-------|------|
| Completed | ✓ | Green (#00C853) | "Completed" |
| Current | ◆ | Blue (#2196F3) | "Current" |
| Pending | ○ | Gray (#9E9E9E) | "Pending" |
| Blocked | ⚠ | Red (#F44336) | "Blocked" |

### Stage Indicator Styling

Linear uses color-coded status pills. Adapt for terminal aesthetics:

```
Questioning → Purple badge, ? icon
Researching → Orange badge, 🔍 icon
Planning → Blue badge, 📋 icon
Executing → Green badge, ⚡ icon
Verifying → Yellow badge, ✓ icon
```

### Typography Hierarchy

- **Milestone name**: 14pt bold, top of panel
- **Stage/section headers**: 12pt semibold, uppercase
- **Phase names**: 11pt regular
- **Plan names**: 10pt regular, indented
- **Todo text**: 10pt regular
- **Metadata**: 9pt light gray

## Controller Navigation Patterns

Terminaut is controller-first. Navigation must work with D-pad + A/B buttons:

| Action | Controller | Keyboard |
|--------|------------|----------|
| Move between sections | D-pad up/down | Arrow up/down |
| Expand/collapse phase | A button | Enter |
| Select todo | A button | Space |
| Open plan detail | A button | Enter |
| Toggle flip-screen | Start button | Cmd+D |
| Scroll within section | D-pad up/down | Arrow up/down |
| Jump to top | L1 trigger | Home |
| Jump to bottom | R1 trigger | End |

**Focus indicator:** Highlight current row with subtle background color change (not just border).

## Edge Cases to Handle

| Edge Case | Behavior |
|-----------|----------|
| No .planning directory | Show empty state: "No GSD project" |
| .planning exists but malformed | Show warning: "GSD files corrupted" |
| Only PROJECT.md, no phases | Show milestone + "No phases yet" |
| Phase with no plans | Show phase with "(No plans)" |
| Current phase not marked in ROADMAP | Infer from STATE.md or show all collapsed |
| Multiple phases marked current | Use first one, log warning |
| Todo with no description | Show filename or "(Untitled)" |
| Plan summary generation fails | Fall back to plan filename |
| WebSocket disconnected | Show stale data with "(last updated: 2m ago)" |

## Complexity Analysis

| Feature | Frontend | Backend (Daemon) | Integration | Total |
|---------|----------|------------------|-------------|-------|
| Milestone display | Low | Low | Low | **Low** |
| Stage indicator | Low | Low | Low | **Low** |
| Phase list | Low | Medium | Low | **Medium** |
| Expanded current phase | Medium | Medium | Low | **Medium** |
| Plan summaries | Low | Low | High | **High** |
| Todo list (basic) | Medium | Medium | Medium | **Medium** |
| Todo grouping | Medium | Low | Low | **Medium** |
| Blocker highlights | Low | Medium | Low | **Medium** |
| Flip-screen dashboard | High | Low | Medium | **High** |
| Velocity metrics | Low | Medium | Low | **Medium** |
| Controller navigation | Medium | N/A | High | **High** |

**Critical complexity drivers:**
- **Plan summaries**: Requires Haiku hook integration, caching, error handling
- **Flip-screen**: New view layer, state management, navigation
- **Controller navigation**: Input handling, focus management, accessibility

## Performance Considerations

Terminal sidebars must be lightweight. VS Code Agent Sessions and claude-tmux-dashboard demonstrate this:

| Concern | Mitigation |
|---------|------------|
| File parsing on UI thread | terminaut-daemon does all parsing, pushes diffs via WebSocket |
| Re-render on every keystroke | Debounced file watching in daemon (500ms), only push changes |
| Large roadmaps (20+ phases) | Virtualized list rendering, only render visible items |
| Plan summary generation lag | Cache summaries, regenerate async, show placeholder while loading |
| WebSocket reconnection storms | Exponential backoff, max 3 retries, fallback to file polling |
| Memory leak from phase expansion state | Weak references, cleanup on project switch |

**Performance budget:** Panel update should be <16ms (60fps). Anything slower feels laggy.

## Sources

### Primary Sources (HIGH confidence)
- [Linear Project Status Documentation](https://linear.app/docs/project-status) - Manual status updates, clean UI patterns
- [IntelliJ IDEA TODO Tool Window](https://www.jetbrains.com/help/idea/using-todo.html) - TODO panel organization, filtering patterns

### Secondary Sources (MEDIUM confidence)
- [VS Code Agent Sessions - Mission Control](https://medium.com/@roman_fedyskyi/mission-control-for-ai-coding-c77d680feb46) - Real-time agent tracking
- [claude-tmux-dashboard GitHub Issue](https://github.com/hesreallyhim/awesome-claude-code/issues/490) - Terminal dashboard patterns
- [Dashboard Anti-Patterns - DesignRush](https://www.designrush.com/agency/ui-ux-design/dashboard/trends/dashboard-design-principles) - Information overload prevention
- [Status Indicator Patterns - Carbon Design System](https://carbondesignsystem.com/patterns/status-indicator-pattern/) - Accessibility requirements
- [Progress Bar UX Examples - BricxLabs](https://bricxlabs.com/blogs/progress-bar-ux-examples) - Progress visualization patterns
- [Sidebar UX Best Practices - UX Planet](https://uxplanet.org/best-ux-practices-for-designing-a-sidebar-9174ee0ecaa2) - Sidebar design principles
- [Notion Project Roadmap Templates](https://www.notion.com/templates/category/project-roadmap) - Phase visualization patterns

### Tertiary Sources (LOW confidence - WebSearch only)
- [Visual Studio 2026 Features](https://indigosoftwarecompany.com/visual-studio-2026-features-and-developer-guide/) - IDE workflow trends
- [Raycast Project Management](https://www.raycast.com/store/category/project-management) - Keyboard-first task UI
- [Workflow Visualization Tools - Teamhood](https://teamhood.com/project-management/workflow-visualization-tools/) - DAG and phase patterns
