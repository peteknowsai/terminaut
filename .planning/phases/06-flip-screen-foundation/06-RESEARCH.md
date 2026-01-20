# Phase 6: Flip Screen Foundation - Research

**Researched:** 2026-01-19
**Domain:** SwiftUI full-screen overlay, game controller input handling, 5-column grid layout
**Confidence:** HIGH

## Summary

This phase builds a full-screen "flip screen" dashboard accessible via L2 hold on the game controller. The flip screen displays GSD project information in a 5-column grid layout: project snapshot (double-width), roadmap view, current phase detail, and two empty columns for Phases 7-8.

The implementation uses SwiftUI's ZStack overlay pattern (not fullScreenCover - which is unavailable on macOS) with state-driven visibility tied to the controller's L2 trigger. The existing `GameControllerManager` already has infrastructure for tracking trigger state, and `SessionState` already contains all required GSD data including phases, milestone, and core value.

**Primary recommendation:** Use ZStack overlay in TerminautRootView with `@Published var flipScreenVisible` driven by L2 trigger state in GameControllerManager. Reuse existing GSDPhasesPanel styling patterns and SessionState data.

## Standard Stack

The established libraries/tools for this domain:

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| SwiftUI | Built-in | UI framework | Native macOS, already used throughout |
| GameController | Built-in | Controller input | Already integrated via GameControllerManager |
| Combine | Built-in | Reactive state | Already used for controller event propagation |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Foundation | Built-in | Data types | Date formatting, string handling |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| ZStack overlay | fullScreenCover | fullScreenCover not available on macOS |
| State-driven visibility | Sheet presentation | Sheets have drag-to-dismiss which conflicts with peek interaction |
| Polling trigger value | pressedChangedHandler only | Handler approach already in place, sufficient |

**Installation:** None required - all built-in frameworks already in use.

## Architecture Patterns

### Recommended Project Structure
```
macos/Sources/Terminaut/
├── FlipScreen/                   # NEW: Flip screen components
│   ├── FlipScreenView.swift      # Main container with 5-column grid
│   ├── ProjectSnapshotColumn.swift  # Column 1: project info
│   ├── RoadmapColumn.swift       # Column 2: all phases
│   └── PhaseDetailColumn.swift   # Column 3: current phase plans
├── TerminautRootView.swift       # ADD: FlipScreen overlay
├── TerminautCoordinator.swift    # ADD: flipScreenVisible state
└── GameControllerManager.swift   # MODIFY: L2 held state tracking
```

### Pattern 1: ZStack Overlay for Full-Screen View
**What:** Show/hide full-screen content via ZStack with state-driven conditional rendering
**When to use:** macOS full-screen overlays (fullScreenCover unavailable)
**Example:**
```swift
// Source: Existing pattern in TerminautRootView.swift
struct TerminautRootView: View {
    @ObservedObject var coordinator: TerminautCoordinator

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // Base content (launcher or session)
            if coordinator.showLauncher {
                LauncherView(...)
            } else if let project = coordinator.activeProject {
                TerminautSessionView(...)
            }

            // Flip screen overlay (shown when L2 held)
            if coordinator.flipScreenVisible {
                FlipScreenView(state: stateWatcher.state)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.1), value: coordinator.flipScreenVisible)
    }
}
```

### Pattern 2: Controller Trigger Hold State
**What:** Track continuous trigger hold via pressedChangedHandler setting @Published bool
**When to use:** Hold-to-show interactions
**Example:**
```swift
// Source: Existing pattern in GameControllerManager.swift
class GameControllerManager: ObservableObject {
    @Published var leftTriggerHeld: Bool = false  // NEW: for flip screen

    private func setupExtendedGamepad(_ gamepad: GCExtendedGamepad) {
        // L2 trigger - flip screen peek
        gamepad.leftTrigger.pressedChangedHandler = { [weak self] _, _, pressed in
            DispatchQueue.main.async {
                self?.leftTriggerHeld = pressed
            }
        }
    }
}
```

### Pattern 3: 5-Column Grid with Variable Widths
**What:** LazyVGrid with 5 columns where first column is double-width
**When to use:** Dashboard layouts with variable column sizing
**Example:**
```swift
// Source: SwiftUI LazyVGrid documentation
struct FlipScreenView: View {
    var body: some View {
        GeometryReader { geometry in
            let totalWidth = geometry.size.width
            let unitWidth = totalWidth / 6  // 6 units: col1=2, cols2-5=1 each

            HStack(spacing: 16) {
                // Column 1: Double-width (2 units)
                ProjectSnapshotColumn(...)
                    .frame(width: unitWidth * 2)

                // Columns 2-5: Equal width (1 unit each)
                RoadmapColumn(...)
                    .frame(width: unitWidth)
                PhaseDetailColumn(...)
                    .frame(width: unitWidth)
                Spacer()  // Empty column 4
                    .frame(width: unitWidth)
                Spacer()  // Empty column 5
                    .frame(width: unitWidth)
            }
            .padding()
        }
    }
}
```

### Pattern 4: Reusing Existing Data Flow
**What:** Access GSD data from SessionStateWatcher already watching project state
**When to use:** Any new panel/view needing GSD information
**Example:**
```swift
// Source: Existing pattern in TerminautSessionView
struct TerminautSessionView: View {
    @StateObject private var stateWatcher = SessionStateWatcher()

    var body: some View {
        ZStack {
            // ... existing terminal + control panel ...

            if coordinator.flipScreenVisible {
                FlipScreenView(state: stateWatcher.state)
            }
        }
        .onAppear {
            stateWatcher.watchProject(path: project.path)
        }
    }
}
```

### Anti-Patterns to Avoid
- **Creating new data watchers:** SessionStateWatcher already has all GSD data - don't create duplicate watchers
- **Using fullScreenCover on macOS:** Not available, use ZStack overlay instead
- **Complex animations for instant switch:** User requested "instant switch, no animation" - use minimal or no transition
- **Keyboard shortcut in this phase:** Deferred per CONTEXT.md - controller only

## Don't Hand-Roll

Problems that look simple but have existing solutions:

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| GSD state fetching | New file parser | `SessionState.gsd` from daemon | Already parsed, enriched, watching for changes |
| Phase list rendering | Custom list | Adapt `GSDPhasesPanel` patterns | Styling already established |
| Progress bar | Custom drawing | `asciiProgressBar()` from PanelStyles.swift | Consistent with control panel |
| Stage colors | New color scheme | Stage colors from `GSDStatusBanner` | Already defined per CONTEXT decisions |
| Controller input | Direct GCController calls | `GameControllerManager` | Already handles debounce, connection, etc. |

**Key insight:** Phase 6 primarily composes existing components and data in a new layout. The daemon already parses all GSD files, SessionStateWatcher already provides reactive updates, and panel styling patterns are established.

## Common Pitfalls

### Pitfall 1: Forgetting Instant Transition
**What goes wrong:** Adding fade or slide animations per default SwiftUI patterns
**Why it happens:** Developer instinct to animate everything
**How to avoid:** CONTEXT.md explicitly states "instant switch, no animation"
**Warning signs:** `.transition()` modifiers, long `animation()` durations

### Pitfall 2: Creating Duplicate State Watchers
**What goes wrong:** FlipScreenView creates its own SessionStateWatcher
**Why it happens:** Seems natural for a "new view" to manage its own data
**How to avoid:** Pass `stateWatcher.state` as parameter from parent
**Warning signs:** Multiple WebSocket connections, stale data

### Pitfall 3: L2 Conflicting with Cursor Mode
**What goes wrong:** L2 triggers flip screen while user is in cursor mode (L2 is mouse hold)
**Why it happens:** Existing code uses L2 for mouse button in cursor mode
**How to avoid:** Check `!cursorModeActive` before setting flipScreenVisible
**Warning signs:** Flip screen flashing during cursor mode use

### Pitfall 4: Overlay Not Covering Terminal
**What goes wrong:** Flip screen appears behind or beside terminal instead of over
**Why it happens:** ZStack ordering, frame modifiers
**How to avoid:** FlipScreenView should be last in ZStack, use `.ignoresSafeArea()`
**Warning signs:** Terminal visible around edges, partial coverage

### Pitfall 5: Empty Columns Taking Wrong Width
**What goes wrong:** Empty columns 4-5 collapse or expand incorrectly
**Why it happens:** Spacer behavior without explicit frame
**How to avoid:** Use empty `Color.clear` with explicit `.frame(width:)` instead of Spacer
**Warning signs:** Columns 2-3 stretched, uneven layout

## Code Examples

Verified patterns from official sources and existing codebase:

### Flip Screen Visibility Toggle
```swift
// Source: Existing TerminautCoordinator pattern, adapted
class TerminautCoordinator: ObservableObject {
    @Published var flipScreenVisible: Bool = false

    private func setupControllerBindings() {
        // Subscribe to L2 held state for flip screen
        controllerManager.$leftTriggerHeld
            .receive(on: DispatchQueue.main)
            .sink { [weak self] held in
                // Don't show flip screen in cursor mode or launcher
                guard let self = self,
                      !self.controllerManager.cursorModeActive,
                      !self.showLauncher else {
                    return
                }
                self.flipScreenVisible = held
            }
            .store(in: &controllerCancellables)
    }
}
```

### Project Snapshot Layout
```swift
// Source: Adapted from GSDStatusBanner and existing panel patterns
struct ProjectSnapshotColumn: View {
    let gsd: SessionState.GSDState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Project label + name
            Text("Project: \(gsd.projectName ?? "Unknown")")
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .foregroundColor(.white)

            // Core value (full text, double-width column accommodates)
            if let coreValue = gsd.coreValue {
                Text(coreValue)
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundColor(.gray)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Progress
            if let phase = gsd.phase, let total = gsd.totalPhases {
                Text("Phase \(phase) of \(total)")
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundColor(.white)
            }

            // ASCII progress bar
            if let progress = gsd.progress {
                HStack(spacing: 4) {
                    Text(asciiProgressBar(percent: Double(progress), width: 20))
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(progressColor(progress))
                    Text("\(progress)%")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(progressColor(progress))
                }
            }

            // Milestone name + description
            if let milestone = gsd.milestone {
                VStack(alignment: .leading, spacing: 4) {
                    Text(milestone.name)
                        .font(.system(size: 15, weight: .medium, design: .monospaced))
                        .foregroundColor(.white)
                    Text(milestone.description)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(.gray)
                }
            }

            // Stage indicator
            if let stage = gsd.stage {
                Text(stage.uppercased())
                    .font(.system(size: 17, weight: .bold, design: .monospaced))
                    .foregroundColor(stageColor(stage))
            }

            Spacer()
        }
        .padding()
        .background(Color.black.opacity(0.8))
    }
}
```

### Roadmap Column (All Phases Expanded)
```swift
// Source: Adapted from GSDPhasesPanel PhaseRow
struct RoadmapColumn: View {
    let phases: [SessionState.GSDState.PhaseInfo]
    let currentPhase: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ROADMAP")
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(phases) { phase in
                        PhaseCard(
                            phase: phase,
                            isCurrent: phase.number == currentPhase
                        )
                    }
                }
            }
        }
        .padding()
        .background(Color.black.opacity(0.8))
    }
}

struct PhaseCard: View {
    let phase: SessionState.GSDState.PhaseInfo
    let isCurrent: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(statusIndicator)
                    .foregroundColor(indicatorColor)
                Text("\(phase.number). \(phase.name)")
                    .foregroundColor(textColor)
            }
            .font(.system(size: 15, design: .monospaced))

            // Goal would go here if available in PhaseInfo
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(isCurrent ? Color.orange.opacity(0.5) : Color.gray.opacity(0.2), lineWidth: 1)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isCurrent ? Color.orange.opacity(0.1) : Color.clear)
                )
        )
    }

    private var statusIndicator: String {
        if phase.isComplete { return "\u{2713}" }  // Checkmark
        if phase.isCurrent { return "\u{25C6}" }   // Diamond
        return "\u{25CB}"  // Circle
    }

    private var indicatorColor: Color {
        if phase.isComplete { return Color(red: 0.4, green: 0.7, blue: 0.5) }
        if phase.isCurrent { return Color(red: 0.9, green: 0.6, blue: 0.3) }
        return .gray
    }

    private var textColor: Color {
        phase.isComplete ? .gray.opacity(0.6) : .white
    }
}
```

### L2 Handler Modification
```swift
// Source: GameControllerManager.swift existing pattern, modified
// In setupExtendedGamepad():
gamepad.leftTrigger.pressedChangedHandler = { [weak self] _, _, pressed in
    guard let self = self else { return }

    DispatchQueue.main.async {
        // NEW: Track L2 held for flip screen
        self.leftTriggerHeld = pressed
    }

    // Existing cursor mode behavior (only when in cursor mode)
    if self.cursorModeActive {
        if pressed {
            self.mouseDown()
        } else {
            self.mouseUp()
        }
    }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| fullScreenCover | ZStack overlay | macOS limitation | fullScreenCover unavailable on macOS |
| Manual file parsing | Daemon enrichment | Phase 1 | All GSD data already in SessionState |
| Separate state per view | Shared SessionStateWatcher | Phase 1 | Single source of truth |

**Deprecated/outdated:**
- fullScreenCover: Not available on macOS, use ZStack overlay

## Open Questions

Things that couldn't be fully resolved:

1. **Phase Goal Text**
   - What we know: ROADMAP.md has phase names, STATUS.md has descriptions
   - What's unclear: PhaseInfo doesn't currently include goal/description text
   - Recommendation: May need daemon enhancement to parse goal from ROADMAP.md, or display phase name only for now

2. **Current Phase Plan Summaries**
   - What we know: planNames array has titles, SUMMARY.md files have completion summaries
   - What's unclear: Whether to show summaries in flip screen phase detail column
   - Recommendation: Claude's discretion per CONTEXT.md - start with plan names only

## Sources

### Primary (HIGH confidence)
- `/Users/pete/Projects/terminaut-ghostty/macos/Sources/Terminaut/GameControllerManager.swift` - Existing controller input patterns
- `/Users/pete/Projects/terminaut-ghostty/macos/Sources/Terminaut/TerminautRootView.swift` - Existing ZStack overlay pattern
- `/Users/pete/Projects/terminaut-ghostty/macos/Sources/Terminaut/SessionState.swift` - GSD data structure
- `/Users/pete/Projects/terminaut-ghostty/macos/Sources/Terminaut/Panels/GSDPhasesPanel.swift` - Phase display patterns
- `/Users/pete/Projects/terminaut-ghostty/macos/Sources/Terminaut/Panels/PanelStyles.swift` - asciiProgressBar, StatusChar
- `/Users/pete/Projects/terminaut-ghostty/daemon/src/types.ts` - Authoritative GSD type definitions

### Secondary (MEDIUM confidence)
- [SwiftUI ZStack documentation](https://developer.apple.com/documentation/swiftui/zstack) - Overlay patterns
- [SwiftUI LazyVGrid documentation](https://developer.apple.com/documentation/swiftui/lazyvgrid) - Grid layout
- [Hacking with Swift - Showing and hiding views](https://www.hackingwithswift.com/books/ios-swiftui/showing-and-hiding-views) - State-driven visibility
- [Swift with Majid - Overlays in SwiftUI](https://swiftwithmajid.com/2023/05/03/the-power-of-overlays-in-swiftui/) - Overlay patterns

### Tertiary (LOW confidence)
- WebSearch results on game controller trigger handling - Confirmed existing approach is standard

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - All built-in frameworks already in use
- Architecture: HIGH - Extends existing patterns directly
- Pitfalls: HIGH - Identified from existing code behavior and CONTEXT.md constraints

**Research date:** 2026-01-19
**Valid until:** 2026-02-19 (30 days - stable domain, existing codebase patterns)
