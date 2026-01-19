# Domain Pitfalls: Terminal Dashboard UI

**Domain:** Real-time dashboard UI for terminal/developer tools
**Researched:** 2025-01-19
**Context:** Adding always-visible control panel to terminal emulator that reads JSON state files

## Critical Pitfalls

Mistakes that cause rewrites, major performance issues, or system instability.

### Pitfall 1: Main Thread Blocking from File I/O

**What goes wrong:** Reading JSON files on the main thread freezes the entire UI whenever the file is written to. In developer tools that update frequently (every prompt in Claude Code), this causes constant stuttering and missed frames.

**Why it happens:**
- SwiftUI view bodies run on main thread
- File reads block until complete
- JSON parsing is synchronous by default
- Developers instinctively reach for `Data(contentsOf:)` which blocks

**Consequences:**
- UI freezes during every state update (noticeable as 50-200ms hitches)
- Terminal rendering drops frames during Claude Code activity
- Game controller input feels laggy/unresponsive
- Scrolling and animations stutter
- User perceives app as "slow" or "broken"

**Prevention:**
```swift
// ❌ WRONG - Blocks main thread
let data = try Data(contentsOf: stateFileURL)
let state = try JSONDecoder().decode(SessionState.self, from: data)

// ✅ CORRECT - Background queue
DispatchQueue.global(qos: .utility).async {
    let data = try? Data(contentsOf: stateFileURL)
    guard let data = data else { return }
    let state = try? JSONDecoder().decode(SessionState.self, from: data)

    DispatchQueue.main.async {
        self.state = state
    }
}
```

**Detection warning signs:**
- Instruments shows "Long View Body" events > 16ms
- Frame drops visible during file writes
- Input latency increases during state updates
- Battery drain increases (CPU spinning on main thread)

**Current implementation:** Terminaut already uses `backgroundQueue` in `SessionState.swift` for file reads. Daemon writes enriched state back to file, but this is async and doesn't block the app.

**References:**
- [Understanding and improving SwiftUI performance](https://developer.apple.com/documentation/Xcode/understanding-and-improving-swiftui-performance)
- [WWDC 2025 - Optimize SwiftUI performance with Instruments](https://developer.apple.com/videos/play/wwdc2025/306/)

---

### Pitfall 2: SwiftUI Re-render Cascade from Shared State

**What goes wrong:** Updating one field in a shared `@Published` state object re-renders ALL views that observe it, even if they don't use the changed field. With 6+ panels watching the same state, one git commit count change re-renders the entire dashboard.

**Why it happens:**
- SwiftUI's `@Published` property wrapper triggers objectWillChange for the entire object
- Views depend on the whole state object, not individual fields
- No built-in field-level change detection in SwiftUI

**Consequences:**
- 60fps terminal rendering drops to 30fps when dashboard updates
- Smooth animations stutter during state changes
- Battery drain from unnecessary view computations
- Poor game controller responsiveness (input feels delayed)

**Prevention:**

**Strategy 1: Granular @Published properties**
```swift
// ❌ WRONG - One property for everything
class SessionStateWatcher: ObservableObject {
    @Published var state: SessionState
}

// ✅ BETTER - Separate published properties
class SessionStateWatcher: ObservableObject {
    @Published var contextPercent: Double = 0
    @Published var gitBranch: String = ""
    @Published var todos: [TodoItem] = []
    @Published var openPRs: [PullRequest] = []
}
```

**Strategy 2: Child ObservableObjects (recommended for this project)**
```swift
class SessionStateWatcher: ObservableObject {
    @Published var git: GitState       // Only GitPanel observes this
    @Published var context: ContextState  // Only ContextPanel observes this
    @Published var todos: TodoState    // Only TodoPanel observes this
}
```

**Strategy 3: Equatable conformance to prevent spurious updates**
```swift
struct SessionState: Equatable {
    // SwiftUI won't trigger update if new value equals old
}
```

**Detection warning signs:**
- SwiftUI Instruments shows views updating that shouldn't be
- All panels flash/re-render simultaneously
- Changing git branch causes Tools panel to re-render (unrelated)
- Frame rate drops correlate with any state change

**Current implementation:** Terminaut uses single `@Published var state: SessionState`. This is a known issue. Daemon sends diffs to minimize impact, but receiving a diff still triggers full state republish.

**Phase mapping:** Phase 2 (Dashboard Polish) should split state into granular observables.

**References:**
- [24 SwiftUI Performance Tips Every iOS Developer Should Know (2025 Edition)](https://medium.com/@ravisolankice12/24-swiftui-performance-tips-every-ios-developer-should-know-2025-edition-723340d9bd79)
- [SwiftUI Performance and Stability: Avoiding the Most Costly Mistakes](https://dev.to/arshtechpro/swiftui-performance-and-stability-avoiding-the-most-costly-mistakes-234c)

---

### Pitfall 3: Race Conditions in Concurrent File Writes

**What goes wrong:** `terminaut-sync.sh` (writes every prompt) and `terminaut-daemon` (enriches state) both write to the same JSON file. Without file locking, writes interleave and corrupt the JSON.

**Why it happens:**
- Bash script writes with `mv temp.json final.json` (not atomic on all filesystems)
- Daemon writes enriched state back after processing
- No coordination between writers
- JSON corruption is silent until app tries to parse

**Consequences:**
- App reads corrupted JSON, parsing fails silently
- State suddenly "resets" to empty when corruption occurs
- Logs show mysterious "unexpected token" errors
- User's todos/context disappear intermittently

**Prevention:**

**Strategy 1: Separate files (RECOMMENDED)**
```bash
# sync script writes:  ~/.terminaut/states/raw/project-X.json
# daemon writes:       ~/.terminaut/states/enriched/project-X.json
# app reads:           enriched/ (or raw/ as fallback)
```

**Strategy 2: File locking**
```bash
# In bash script
(
  flock -x 200
  cat > "$STATE_FILE"
) 200>/tmp/terminaut-lock-${project_name}
```

**Strategy 3: Atomic writes with fsync**
```typescript
// In daemon
await writeFile(tmpFile, json);
await rename(tmpFile, finalFile);  // atomic on macOS
```

**Current implementation:** Both write to same file. Race condition exists but low probability because:
- Daemon debounces 50ms
- Sync script uses `mv` (usually atomic)
- WebSocket pushes updates instead of relying on file

**Risk:** If daemon crashes or WebSocket disconnects, file fallback may hit race condition.

**Phase mapping:** Phase 3 (Daemon Reliability) should implement separate raw/enriched files.

**References:**
- [Concurrently write one JSON file from multiple processes](https://gist.github.com/stekhn/d3170b5a4b0d8b02f2d4805b24d98281)
- [Understanding Race Conditions: Causes, Risks, and Mitigation Strategies](https://medium.com/@geeky.vartika/understanding-race-conditions-causes-risks-and-mitigation-strategies-2de5bd210327)

---

### Pitfall 4: Daemon Death Without App Awareness

**What goes wrong:** LaunchAgent daemon crashes or is killed by user. App's WebSocket connection retries forever but never establishes. File fallback polling continues, but enriched state (git/PRs/skills) stops updating.

**Why it happens:**
- LaunchAgent doesn't auto-restart on crash by default
- App only knows "not connected" but doesn't know why
- User has no visibility into daemon health
- No health check before app launch

**Consequences:**
- Dashboard shows stale git info (says "main" when on feature branch)
- PRs list doesn't update when new PR created
- Skills panel empty even though skills exist
- User assumes app is broken, not daemon

**Prevention:**

**Strategy 1: LaunchAgent auto-restart**
```xml
<key>KeepAlive</key>
<dict>
    <key>SuccessfulExit</key>
    <false/>  <!-- Restart if exits with non-zero -->
</dict>
<key>ThrottleInterval</key>
<integer>5</integer>
```

**Strategy 2: Health check on app launch**
```swift
func checkDaemonHealth() async -> Bool {
    do {
        let (data, response) = try await URLSession.shared.data(
            from: URL(string: "http://localhost:19876/health")!
        )
        let health = try JSONDecoder().decode(HealthResponse.self, from: data)
        return health.status == "ok"
    } catch {
        return false
    }
}

// Show alert if daemon not healthy
```

**Strategy 3: Daemon status indicator in UI**
```swift
// In control panel header
HStack {
    Circle()
        .fill(isConnected ? Color.green : Color.red)
        .frame(width: 8, height: 8)
    Text(isConnected ? "Live" : "Offline")
}
```

**Current implementation:** Daemon has health endpoint. App tracks `isConnected` but doesn't display it. LaunchAgent exists but doesn't have KeepAlive configured.

**Phase mapping:** Phase 3 (Daemon Reliability) should add auto-restart and health UI.

**References:**
- [macOS Apps With Embedded Daemons](https://dev.to/brysontyrrell/macos-apps-with-embedded-daemons-333a)
- [LaunchAgents and LaunchDaemons on macOS: A Complete and Secure Guide](https://mundobytes.com/en/How-to-use-launchagents-and-launchdaemons-on-macOS/)

---

### Pitfall 5: FSEvents Battery Drain from Recursive Directory Watching

**What goes wrong:** Using FSEvents to watch `~/.terminaut/states/` recursively causes system to monitor the entire directory tree. If any app writes to subdirectories (logs, caches), watcher triggers constantly.

**Why it happens:**
- FSEvents monitors entire subtree by default
- Developers forget to use `kFSEventStreamCreateFlagFileEvents` for file-level watching
- `.terminaut/` may contain logs, temp files, backups
- Battery impact compounds over hours

**Consequences:**
- Battery drains 10-15% faster than expected
- System energy impact shows app as "significant"
- Fan spins up on MacBook Pro
- App gets flagged by macOS power management

**Prevention:**

**Strategy 1: Dispatch source for single directory (RECOMMENDED)**
```swift
let fd = open(statesDirPath, O_EVTONLY)
let source = DispatchSource.makeFileSystemObjectSource(
    fileDescriptor: fd,
    eventMask: .write,
    queue: backgroundQueue
)
source.setEventHandler { [weak self] in
    // Only triggers for writes to states/ itself
}
```

**Strategy 2: File-level FSEvents with flag**
```swift
let flags: FSEventStreamCreateFlags =
    FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents)
// Triggers only for specific files, not directories
```

**Strategy 3: WebSocket primary, file fallback only (CURRENT)**
```swift
// Only poll file when WebSocket disconnected
if !isConnected {
    startFileFallback()  // 1-second polling
} else {
    stopFileFallback()   // No file watching
}
```

**Current implementation:** Terminaut uses WebSocket-first with file polling fallback (1-second timer). This is acceptable because:
- File fallback only active when daemon down
- Polling is coarse (1 second) not fine-grained
- Stops when WebSocket reconnects

**Risk:** If daemon reliability issues cause extended fallback periods, battery drain could be noticeable.

**Phase mapping:** Phase 3 (Daemon Reliability) should minimize fallback usage.

**References:**
- [Using FileSystemEvent to monitor a directory](https://developer.apple.com/forums/thread/115387)
- [FSWatcher: A high-performance, Swift-native file system watcher](https://github.com/okooo5km/FSWatcher)

---

## Moderate Pitfalls

Mistakes that cause delays or technical debt but are recoverable.

### Pitfall 6: Debounce Too Short, Updates Too Frequent

**What goes wrong:** Daemon's 50ms debounce is too short. Claude Code's statusline updates on every prompt, and rapid back-and-forth conversation causes state file writes every 50ms. SwiftUI re-renders 20 times per second.

**Why it happens:**
- 50ms debounce optimizes for "instant" visual feedback
- Doesn't account for rapid-fire prompts
- UI update cost underestimated

**Prevention:**
- Monitor UI re-render frequency in Instruments
- Increase debounce to 200-300ms if >10 updates/second observed
- Use exponential backoff: 50ms → 100ms → 200ms if high frequency detected

**Detection:**
- SwiftUI Instruments shows >10 view body executions per second
- Battery impact increases during active Claude sessions
- Terminal frame rate unstable (varies 30-60fps)

**Current implementation:** 50ms debounce in daemon. May be acceptable with diff-based updates.

**Phase mapping:** Phase 4 (Performance) should tune debounce based on real usage.

---

### Pitfall 7: JSON Parsing in Hot Path

**What goes wrong:** Every state update parses the entire JSON file, even if only one field changed. With large transcript files (todos extracted from transcript), parsing becomes slow.

**Why it happens:**
- `JSONDecoder` decodes entire object graph every time
- No incremental parsing in Swift's JSONDecoder
- Todos list can grow to 100+ items

**Prevention:**

**Strategy 1: Diff-based updates (CURRENT)**
```typescript
// Daemon only sends changed fields via WebSocket
const diff = diffStates(lastState, enrichedState);
if (diff.hasChanges) {
    broadcast(project, enrichedState, diff.changes);
}
```

**Strategy 2: Lazy decoding for large fields**
```swift
struct SessionState: Codable {
    let projectName: String
    let contextPercent: Double

    // Heavy fields decoded lazily
    private var _todos: Data?
    var todos: [TodoItem] {
        get { ... decode _todos only when accessed ... }
    }
}
```

**Current implementation:** Daemon sends diffs, app applies them via `applyDiff()`. File fallback still parses full JSON, but only used when WebSocket down.

**Phase mapping:** Phase 4 (Performance) should profile JSON parsing overhead.

---

### Pitfall 8: Information Overload - Too Many Panels

**What goes wrong:** Six panels compete for attention. User doesn't know where to look. Critical info (context % high) gets missed because user is focused on Git panel.

**Why it happens:**
- Dashboard shows everything equally
- No visual hierarchy or priority signaling
- All panels update simultaneously (distracting)

**Consequences:**
- User misses context window filling up (loses work when limit hit)
- Important PR updates not noticed
- Cognitive load increases, defeats purpose of "at a glance" UI

**Prevention:**

**Strategy 1: Visual priority system**
```swift
// Critical alerts bubble to top
if contextPercent > 90 {
    // Show prominent warning banner above all panels
}
```

**Strategy 2: Progressive disclosure**
```swift
// Default: Show 3 most important panels
// User can expand to see all 6
```

**Strategy 3: Attention signals**
```swift
// Panel "pulses" when important change occurs
if todos.hasNewBlockingItem {
    panelBorder.flashRed()
}
```

**Research findings:** Study from 2025 shows 76% of organizations admit dashboard cognitive burden creates developer stress. Dashboard overload occurs when tracking too many KPIs without linking them to decisions. Progressive disclosure techniques cut cognitive load by up to 40%.

**Phase mapping:** Phase 5 (UX Polish) should implement priority system based on user testing.

**References:**
- [Reducing Developer Cognitive Load in 2025](https://www.agileanalytics.cloud/blog/reducing-cognitive-load-the-missing-key-to-faster-development-cycles)
- [Dashboard Design for SaaS: Information Architecture That Prevents Cognitive Overload](https://www.sanjaydey.com/saas-dashboard-design-information-architecture-cognitive-overload/)

---

### Pitfall 9: WebSocket Reconnect Storm

**What goes wrong:** When daemon restarts, all connected apps (multiple Terminaut windows) reconnect simultaneously. Each requests full state for all projects. Daemon gets overwhelmed processing 10+ state enrichments in parallel.

**Why it happens:**
- No backoff on reconnection
- No rate limiting in daemon
- All clients use same 5-second reconnect interval

**Prevention:**

**Strategy 1: Exponential backoff with jitter**
```swift
var reconnectDelay: TimeInterval = 5.0

func handleDisconnect() {
    let jitter = Double.random(in: 0...1.0)
    reconnectTimer = Timer.scheduledTimer(
        withTimeInterval: reconnectDelay + jitter,
        repeats: false
    ) { [weak self] in
        self?.connectWebSocket()
    }
    reconnectDelay = min(reconnectDelay * 2, 60.0)  // Cap at 60s
}
```

**Strategy 2: Daemon rate limiting**
```typescript
// Queue enrichment requests, process max 3 concurrent
const enrichmentQueue = new PQueue({ concurrency: 3 });
```

**Current implementation:** 5-second fixed reconnect delay. No rate limiting in daemon.

**Phase mapping:** Phase 3 (Daemon Reliability) should add backoff and rate limiting.

**References:**
- [WebSocket Connection Stability for Real-Time Mobile Applications](https://yrkan.com/blog/websocket-mobile-testing/)

---

### Pitfall 10: Game Controller Focus Stealing

**What goes wrong:** When SwiftUI views gain focus (via tab navigation or mouse click), game controller's A button triggers the view's default action instead of custom handler. Navigation breaks.

**Why it happens:**
- SwiftUI's focus system intercepts button presses
- `.onButtonPress()` handler never fires when view focused
- VoiceOver makes it worse (changes button mapping)

**Prevention:**

**Strategy 1: Global event handler, not view-level**
```swift
// In TerminautCoordinator (NSApplication level)
NSEvent.addLocalMonitorForEvents(matching: .gesture) { event in
    // Handle controller input before SwiftUI focus system
    if isControllerInput(event) {
        handleControllerInput(event)
        return nil  // Swallow event
    }
    return event
}
```

**Strategy 2: Disable focus for controller navigation**
```swift
.focusable(false)  // Prevent SwiftUI focus
.accessibilityHidden(true)  // Don't advertise to VoiceOver
```

**Current implementation:** Not yet implemented. Game controller support is in "Needs Work" list.

**Phase mapping:** Phase 6 (Controller Input) will hit this. Need to design around SwiftUI focus issues early.

**References:**
- [Virtual Controller — SwiftUI, SpriteKit, and Game Controller Framework](https://gstvdfnbch.medium.com/implementing-virtual-controller-swiftui-spritekit-and-game-controller-framework-237fdfcbac38)
- [Handle Keyboard Presses Using SwiftUI in macOS](https://swiftjectivec.com/Handling-Keyboard-Presses-in-SwiftUI-for-macOS/)

---

## Minor Pitfalls

Mistakes that cause annoyance but are quickly fixable.

### Pitfall 11: Stale State on App Backgrounding

**What goes wrong:** User switches to browser, makes new PR on GitHub. Switches back to Terminaut. Dashboard still shows old PR list because daemon's git/GitHub polling only runs on state file changes.

**Prevention:**
- Daemon polls git status every 30 seconds (not just on state change)
- App detects returning from background, requests fresh state
- User can manually refresh with controller button

**Phase mapping:** Phase 3 (Daemon Reliability) should add background polling.

---

### Pitfall 12: No Visual Feedback on State Update

**What goes wrong:** State changes happen silently. User doesn't know if dashboard is updating or frozen.

**Prevention:**
- Subtle pulse animation on panel when it updates
- "Last updated 5s ago" timestamp in corner
- Connection indicator (green dot = live updates)

**Phase mapping:** Phase 5 (UX Polish) should add update indicators.

---

### Pitfall 13: Hard-Coded Port Conflicts

**What goes wrong:** Port 19876 in use by another service. Daemon fails to start, logs cryptic error. App shows "offline" with no explanation.

**Prevention:**
- Daemon tries port 19876, falls back to 19877, 19878, etc.
- Writes actual port to `~/.terminaut/daemon-port` file
- App reads port file instead of hard-coding

**Phase mapping:** Phase 3 (Daemon Reliability) should add port auto-discovery.

---

### Pitfall 14: Transcript Parsing Fragility

**What goes wrong:** `terminaut-sync.sh` extracts todos from transcript using grep/jq. If transcript format changes in Claude Code update, parsing breaks silently.

**Prevention:**
- Defensive parsing with error handling
- Validate extracted todos structure before writing
- Log parsing failures to debug file
- Fallback to preserving existing todos if parse fails

**Current implementation:** Script preserves existing todos if no new ones found. Good defensive pattern.

**Phase mapping:** Phase 7 (Hardening) should add schema validation.

---

## Phase-Specific Warnings

| Phase Topic | Likely Pitfall | Mitigation |
|-------------|---------------|------------|
| Dashboard Polish (P2) | Re-render cascade from shared state | Split into granular ObservableObjects |
| Daemon Reliability (P3) | Daemon crashes, app unaware | Health checks, auto-restart, status UI |
| Performance (P4) | Frame drops during state updates | Profile with Instruments, tune debounce |
| UX Polish (P5) | Information overload, cognitive burden | Priority system, progressive disclosure |
| Controller Input (P6) | Focus stealing by SwiftUI | Global event handler, disable view focus |
| Hardening (P7) | Race conditions, corrupted state | Separate raw/enriched files, validation |

---

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| SwiftUI Performance | HIGH | Apple official docs, WWDC 2025 sessions, multiple verified sources |
| WebSocket Stability | HIGH | Multiple production implementations documented |
| File Race Conditions | MEDIUM | Theoretical understanding, but specific testing needed for Bun+Bash combo |
| Game Controller | MEDIUM | Based on developer reports, not official Apple guidance |
| Battery Impact | MEDIUM | General FSEvents knowledge, but need profiling with actual Terminaut usage |
| Cognitive Load | HIGH | Multiple 2025 studies on dashboard design |

---

## Critical Recommendations

1. **Phase 2 (Dashboard Polish):** Split `SessionState` into granular observables (Git, Context, Todos, etc.) to prevent re-render cascade. This is the highest-impact performance fix.

2. **Phase 3 (Daemon Reliability):** Separate raw/enriched state files to eliminate race conditions. Add LaunchAgent KeepAlive and health check UI.

3. **Phase 4 (Performance):** Profile with Instruments during active Claude Code sessions. Tune debounce based on real update frequency (may need to increase to 200-300ms).

4. **Phase 5 (UX Polish):** Implement visual priority system. Don't show all 6 panels equally. Context % high = urgent, new PR = info, todos = reference.

5. **Phase 6 (Controller Input):** Use global event handler at NSApplication level, not SwiftUI view level. Test extensively with VoiceOver ON (different button mappings).

---

## Research Sources

### SwiftUI Performance
- [WWDC 2025 - Optimize SwiftUI performance with Instruments](https://dev.to/arshtechpro/wwdc-2025-optimize-swiftui-performance-with-instruments-4o4j)
- [24 SwiftUI Performance Tips Every iOS Developer Should Know (2025 Edition)](https://medium.com/@ravisolankice12/24-swiftui-performance-tips-every-ios-developer-should-know-2025-edition-723340d9bd79)
- [Understanding and improving SwiftUI performance | Apple Developer Documentation](https://developer.apple.com/documentation/Xcode/understanding-and-improving-swiftui-performance)

### WebSocket & Daemon Stability
- [WebSocket Connection Failed: Troubleshooting & Solutions for 2025](https://www.videosdk.live/developer-hub/websocket/websocket-connection-failed)
- [Keepalive and latency - websockets documentation](https://websockets.readthedocs.io/en/stable/topics/keepalive.html)
- [macOS Apps With Embedded Daemons](https://dev.to/brysontyrrell/macos-apps-with-embedded-daemons-333a)

### File System & State Management
- [Concurrently write one JSON file from multiple processes](https://gist.github.com/stekhn/d3170b5a4b0d8b02f2d4805b24d98281)
- [Understanding Race Conditions: Causes, Risks, and Mitigation Strategies](https://medium.com/@geeky.vartika/understanding-race-conditions-causes-risks-and-mitigation-strategies-2de5bd210327)
- [FSWatcher: A high-performance, Swift-native file system watcher](https://github.com/okooo5km/FSWatcher)

### Dashboard Design & Cognitive Load
- [Reducing Developer Cognitive Load in 2025](https://www.agileanalytics.cloud/blog/reducing-cognitive-load-the-missing-key-to-faster-development-cycles)
- [Dashboard Design for SaaS: Information Architecture That Prevents Cognitive Overload](https://www.sanjaydey.com/saas-dashboard-design-information-architecture-cognitive-overload/)
- [UX Strategies For Real-Time Dashboards — Smashing Magazine](https://www.smashingmagazine.com/2025/09/ux-strategies-real-time-dashboards/)

### Game Controller & Input Handling
- [Virtual Controller — SwiftUI, SpriteKit, and Game Controller Framework](https://gstvdfnbch.medium.com/implementing-virtual-controller-swiftui-spritekit-and-game-controller-framework-237fdfcbac38)
- [Handle Keyboard Presses Using SwiftUI in macOS](https://swiftjectivec.com/Handling-Keyboard-Presses-in-SwiftUI-for-macOS/)

### Terminal Emulator Architecture
- [State of Terminal Emulators in 2025: The Errant Champions](https://www.jeffquast.com/post/state-of-terminal-emulation-2025/)
- [Terminal Spec: Synchronized Output](https://gist.github.com/christianparpart/d8a62cc1ab659194337d73e399004036)
