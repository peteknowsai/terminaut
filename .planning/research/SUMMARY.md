# Project Research Summary

**Project:** Terminaut GSD Dashboard Integration
**Domain:** Real-time dashboard UI for terminal-based developer workflow
**Researched:** 2026-01-19
**Confidence:** HIGH

## Executive Summary

Terminaut is a Ghostty fork transforming a MacBook Pro 16" into a dedicated Claude Code appliance with game controller navigation and always-visible control panels. Adding GSD workflow visibility requires extending an existing, well-designed WebSocket-based state synchronization system. The core architecture is sound: a background daemon handles heavy I/O (file watching, git/GitHub API calls, state enrichment), pushes updates via WebSocket, and SwiftUI renders from a single source of truth.

The recommended approach is incremental. The data pipeline (Claude Code statusline to daemon to SwiftUI) already exists and handles similar data (todos, git status, PRs). GSD state follows the same pattern: terminaut-sync.sh writes basic state, daemon enriches it, WebSocket pushes to UI. The primary work is UI components (GSDPanel, status banner) and extending the state model to include phase/plan hierarchy.

Key risks center on **performance during rapid updates** (SwiftUI re-render cascade from shared state) and **daemon reliability** (crashes leave UI stale without user awareness). Both are known issues with documented mitigations. The existing debouncing (50ms) and diff-based updates provide a solid foundation, but profiling during real Claude Code sessions will determine if tuning is needed.

## Key Findings

### Recommended Stack

SwiftUI with the `@Observable` macro (Swift 5.9+, macOS 14+) is the modern approach for reactive state management, offering 2-3x fewer view updates than ObservableObject. The existing implementation uses ObservableObject and works, but migration to @Observable should happen when adding new panels to maximize performance.

**Core technologies:**
- **@Observable macro:** State management — granular change tracking, less boilerplate, 2-3x performance improvement over @Published
- **URLSessionWebSocketTask:** Real-time updates — native WebSocket, no dependencies, production-proven since iOS 13
- **AsyncThrowingStream:** Message iteration — wraps WebSocket receive() for clean for-await loops (optional modernization)
- **DispatchQueue (background):** I/O operations — all file reads/JSON parsing off main thread, mandatory for 60fps
- **JSONDecoder + Codable:** State parsing — sufficient for <10KB files, no need for ZippyJSON

**Critical requirement:** All file I/O and JSON parsing must happen on background queues. Even 1ms of blocking causes dropped frames.

### Expected Features

**Must have (table stakes):**
- Stage indicator (Questioning/Researching/Planning/Executing/Verifying)
- Phase list with status icons (completed/current/pending)
- Current phase expanded with plans listed
- Progress visualization (milestone-level)
- Todo list (merged GSD + native Claude Code todos)
- Empty state handling (when no GSD project)

**Should have (differentiators):**
- Plan summaries (AI-generated via Haiku) — understand plan without reading file
- Blocker highlights — proactive problem surfacing
- Keyboard/controller navigation — critical for Terminaut's controller-first UX
- Flip-screen dashboard — deep dive when glance view isn't enough

**Defer to v2+:**
- Velocity metrics (plans/day, time per phase)
- Activity feed/timeline (too narrow in sidebar)
- Inline graphs/charts (cognitive load, save for flip-screen)
- Nested todo hierarchy (flat list with grouping is sufficient)

**Anti-features to avoid:**
- Real-time file watching in SwiftUI (use daemon push model)
- Inline file editing (this is a viewer, not editor)
- Percentage indicators everywhere (use icons, one progress bar at milestone level)
- Duplicating git/PR panel data (GSD panel shows only GSD-specific state)

### Architecture Approach

The architecture follows a **daemon-first, push-based pattern** where heavy work happens in the background daemon (file watching, git/GitHub API calls, state enrichment), and SwiftUI renders pre-computed state pushed via WebSocket. This prevents UI freezing during Claude Code activity.

**Major components:**
1. **terminaut-sync.sh** — writes basic state (context %, todos) from Claude Code statusline to JSON
2. **terminaut-daemon** — watches files, enriches state (git/PRs/skills/GSD), broadcasts diffs via WebSocket
3. **SessionStateWatcher** — WebSocket client with file polling fallback, publishes state to SwiftUI
4. **ControlPanelView** — container for stateless panel components that render from SessionState
5. **Individual Panels** — stateless components receiving state slice as parameter

**Data flow:**
```
Claude Code activity
    -> terminaut-sync.sh writes JSON
    -> daemon enriches + broadcasts diff
    -> SessionStateWatcher receives via WebSocket
    -> SwiftUI observes @Published state
    -> Only affected panels re-render
```

### Critical Pitfalls

1. **Main thread blocking from file I/O** — All file reads/JSON parsing must use background queues. Current implementation does this correctly via `backgroundQueue.async`. Verify new code follows pattern.

2. **SwiftUI re-render cascade** — Single `@Published var state` triggers all panel re-renders. Split into granular observables (GitState, ContextState, TodoState) or migrate to @Observable for property-level tracking.

3. **Race conditions in concurrent file writes** — terminaut-sync.sh and daemon both write to same JSON file. Use separate raw/enriched directories or implement file locking. WebSocket pushes mask this issue but fallback path is vulnerable.

4. **Daemon death without app awareness** — If daemon crashes, UI shows stale data with no indication. Add LaunchAgent KeepAlive, health check UI, and connection status indicator.

5. **Focus stealing by SwiftUI for controller input** — SwiftUI focus system intercepts game controller button presses. Use global NSEvent handler at application level, not view-level handlers.

## Implications for Roadmap

Based on research, suggested phase structure:

### Phase 1: GSD Data Pipeline
**Rationale:** Must establish data flow before building UI. Extends existing proven pattern.
**Delivers:** GSD state flowing from `.planning/` files through daemon to SwiftUI
**Addresses:** Foundation for all features, defines JSON schema
**Avoids:** Building UI against unstable data contract

Key work:
- Define GSD state JSON schema (phases, plans, status, progress)
- Extend terminaut-sync.sh to read `.planning/STATE.md` and `.planning/ROADMAP.md`
- Update daemon enricher to parse GSD state
- Verify end-to-end: .planning -> daemon -> WebSocket -> SessionState.gsd

### Phase 2: GSD Status Banner
**Rationale:** Quick win that validates data pipeline. Minimal UI surface.
**Delivers:** Always-visible GSD status in control panel header
**Uses:** Existing GSDStatusBanner component (partially implemented)
**Implements:** Stage indicator, phase/plan display, progress bar

Key work:
- Verify GSDStatusBanner displays with real data
- Add stage indicator with color-coded styling
- Display phase X of Y, plan X of Y
- Milestone-level progress bar

### Phase 3: GSD Panel with Hierarchy
**Rationale:** Core feature — expandable phase/plan tree view
**Delivers:** Collapsible panel showing full GSD workflow state
**Addresses:** Phase list with status, expanded current phase, plan listing
**Avoids:** Information overload via progressive disclosure (only current phase expanded)

Key work:
- Create GSDPanel component following existing panel pattern
- Implement collapsible sections (custom toggle, not DisclosureGroup)
- Show phase status icons (checkmark/diamond/circle)
- List plans under expanded phases
- Handle empty state (no .planning directory)

### Phase 4: Daemon Reliability
**Rationale:** Without this, UI degrades silently when daemon fails
**Delivers:** Robust background processing with user-visible health status
**Avoids:** Stale data, race conditions, reconnection storms

Key work:
- Add KeepAlive to LaunchAgent for auto-restart
- Separate raw/enriched state files (eliminate race condition)
- Add health check on app launch
- Show connection status indicator in UI
- Implement exponential backoff with jitter for reconnection

### Phase 5: Performance Optimization
**Rationale:** Profile real usage before optimizing. Research shows current architecture should be fine, but validate.
**Delivers:** Smooth 60fps during rapid Claude Code activity

Key work:
- Profile with Xcode Instruments during active session
- Migrate SessionStateWatcher to @Observable if needed
- Split state into granular observables if re-render cascade detected
- Tune daemon debounce (50ms may need increase to 200-300ms)
- Consider AsyncThrowingStream for WebSocket modernization

### Phase 6: Controller Navigation
**Rationale:** Core UX differentiator, but depends on stable UI first
**Delivers:** Full D-pad navigation of GSD panel

Key work:
- Implement global NSEvent handler for controller input
- Disable SwiftUI focus on GSD panel components
- D-pad up/down navigates between panels
- D-pad up/down within panel navigates items
- A button expands/collapses or activates
- Test with VoiceOver enabled (different button mappings)

### Phase 7: UX Polish
**Rationale:** Based on user testing results from previous phases
**Delivers:** Refined information hierarchy and visual feedback

Key work:
- Implement priority system (context % high = urgent banner)
- Add update pulse animation on state changes
- "Last updated" timestamp
- Keyboard navigation (arrow keys mirror controller)
- Plan summaries via Haiku (if proven valuable)

### Phase Ordering Rationale

- **Data pipeline first:** UI depends on stable data contract. Can't build panels without defined state schema.
- **Banner before panel:** Validates pipeline with minimal UI risk. Quick feedback on whether data is correct.
- **Panel before reliability:** Want functional UI before hardening. Can accept some daemon instability during development.
- **Reliability before performance:** No point optimizing unstable system. Fix crashes first, then tune.
- **Performance before controller:** Controller navigation depends on responsive UI. Can't validate UX if frames dropping.
- **Controller before polish:** Polish decisions depend on how controller navigation feels. Avoid premature optimization.

### Research Flags

**Phases likely needing deeper research during planning:**
- **Phase 3 (GSD Panel):** May need research on handling large phase/plan hierarchies (20+ phases). Start with accordion pattern, validate with real projects.
- **Phase 6 (Controller):** SwiftUI focus system poorly documented for game controllers. Need prototyping to validate global event approach.

**Phases with standard patterns (skip research-phase):**
- **Phase 1 (Data Pipeline):** Extends existing pattern, well-documented JSON/WebSocket flow
- **Phase 2 (Status Banner):** Simple UI component, no unknowns
- **Phase 4 (Daemon Reliability):** LaunchAgent patterns well-documented, health checks standard practice
- **Phase 5 (Performance):** Apple provides excellent tooling (Instruments), @Observable migration documented

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | @Observable, URLSessionWebSocketTask, async/await all official Apple with 2025 docs and WWDC sessions |
| Features | MEDIUM | Based on Linear, VS Code, IntelliJ patterns. GSD-specific features are novel, need user validation |
| Architecture | HIGH | Existing Terminaut architecture is sound. Extension follows proven patterns |
| Pitfalls | HIGH | SwiftUI performance issues well-documented. Daemon reliability patterns established |

**Overall confidence:** HIGH

The existing architecture is well-designed for this use case. Research confirms current patterns (WebSocket push, background processing, stateless panels) are industry best practices for 2025. Primary uncertainty is feature prioritization — what GSD info is actually useful at a glance vs. information overload.

### Gaps to Address

- **GSD state file format:** Need to define exact JSON schema for .planning state. Suggested schema in ARCHITECTURE.md provides starting point.
- **Haiku integration for summaries:** High-value feature but requires hook integration. Defer decision until basic panels proven useful.
- **Multi-project scaling:** Research focused on single project. Terminaut supports multiple sessions — need to verify state management scales.
- **User validation:** Feature prioritization based on industry patterns, not user testing. Plan for iteration based on feedback.

## Sources

### Primary (HIGH confidence)
- [Apple: Migrating to @Observable](https://developer.apple.com/documentation/SwiftUI/Migrating-from-the-observable-object-protocol-to-the-observable-macro)
- [Apple: URLSessionWebSocketTask](https://developer.apple.com/documentation/foundation/urlsessionwebsockettask)
- [WWDC 2025: Optimize SwiftUI performance with Instruments](https://developer.apple.com/videos/play/wwdc2025/306/)
- [Apple: Understanding and improving SwiftUI performance](https://developer.apple.com/documentation/Xcode/understanding-and-improving-swiftui-performance)

### Secondary (MEDIUM confidence)
- [Antoine van der Lee: @Observable Macro performance](https://www.avanderlee.com/swiftui/observable-macro-performance-increase-observableobject/) — 2-3x render reduction benchmarks
- [Linear Project Status](https://linear.app/docs/project-status) — Clean status indicator patterns
- [Carbon Design System: Status Indicators](https://carbondesignsystem.com/patterns/status-indicator-pattern/) — Accessibility requirements (3+ elements)
- [JetBrains Terminal Architecture](https://blog.jetbrains.com/idea/2025/04/jetbrains-terminal-a-new-architecture/) — Pipeline pattern validation

### Tertiary (LOW confidence)
- [Medium: Combine vs async/await in 2025](https://medium.com/@rajputpragat/combine-vs-async-await-in-2025-is-combine-still-relevant-134ef8449a22) — async/await primacy consensus
- [Smashing Magazine: UX Strategies for Real-Time Dashboards](https://www.smashingmagazine.com/2025/09/ux-strategies-real-time-dashboards/) — Cognitive load patterns

---
*Research completed: 2026-01-19*
*Ready for roadmap: yes*
