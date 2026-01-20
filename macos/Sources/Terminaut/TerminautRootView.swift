import SwiftUI
import AppKit
import GhosttyKit
import Combine

/// Root view for Terminaut - switches between launcher and session
/// Lives in a single fullscreen window, no window management needed
struct TerminautRootView: View {
    @EnvironmentObject private var ghostty: Ghostty.App
    @ObservedObject var coordinator: TerminautCoordinator

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if coordinator.showSettings {
                TerminautSettingsView(
                    onBack: {
                        coordinator.returnToLauncher()
                    }
                )
                .transition(.opacity)
            } else if coordinator.showLauncher {
                LauncherView(
                    projectStore: ProjectStore.shared,
                    activeProjectIdsOrdered: coordinator.activeProjectIdsOrdered,
                    onSelect: { project in
                        print("🟢 LauncherView onSelect: \(project.name)")
                        coordinator.launchProject(project)
                    },
                    onFreshSession: { project in
                        coordinator.launchFreshSession(project)
                    },
                    onResumeSession: { project, sessionId in
                        coordinator.resumeSession(project, sessionId: sessionId)
                    },
                    onOpenSettings: {
                        coordinator.showSettingsScreen()
                    }
                )
                .transition(.opacity)
            } else if let project = coordinator.activeProject {
                TerminautSessionView(
                    coordinator: coordinator,
                    project: project,
                    onReturnToLauncher: {
                        coordinator.returnToLauncher()
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: coordinator.showLauncher)
        .animation(.easeInOut(duration: 0.2), value: coordinator.showSettings)
    }
}

/// Session view with embedded terminal and control panel
struct TerminautSessionView: View {
    @ObservedObject var coordinator: TerminautCoordinator
    let project: Project
    let onReturnToLauncher: () -> Void

    @EnvironmentObject private var ghostty: Ghostty.App
    @StateObject private var stateWatcher = SessionStateWatcher()

    // Flip screen overlay state (L2 trigger held)
    @State private var showFlipScreen: Bool = false
    @State private var flipScreenCancellable: AnyCancellable?

    // Control panel takes 25% of width
    private let controlPanelRatio: CGFloat = 0.25

    /// Get current session's surface view
    private var currentSurfaceView: Ghostty.SurfaceView? {
        guard coordinator.selectedSessionIndex < coordinator.activeSessions.count else { return nil }
        return coordinator.activeSessions[coordinator.selectedSessionIndex].surfaceView
    }

    var body: some View {
        let closeSurfacePublisher = NotificationCenter.default.publisher(for: Notification.Name("com.mitchellh.ghostty.closeSurface"))

        ZStack {
            GeometryReader { geometry in
                HStack(spacing: 0) {
                    // Left 75%: Tab bar + Terminal
                    VStack(spacing: 0) {
                        // Tab bar (only show if multiple sessions)
                        if coordinator.activeSessions.count > 1 {
                            TabBarView(
                                sessions: coordinator.activeSessions,
                                selectedIndex: coordinator.selectedSessionIndex,
                                onSelect: { index in
                                    coordinator.switchToSession(at: index)
                                },
                                onClose: { index in
                                    coordinator.closeSession(at: index)
                                }
                            )
                        }

                        // Terminal with copy indicator overlay
                        terminalPane
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .copyIndicator()
                    }
                    .frame(width: geometry.size.width * 0.75)

                    // Right 25%: Control Panel
                    ControlPanelView(
                        project: project,
                        stateWatcher: stateWatcher,
                        onReturnToLauncher: onReturnToLauncher,
                        onTeleport: { sessionId in
                            coordinator.teleportToSession(sessionId)
                        }
                    )
                    .frame(width: geometry.size.width * 0.25)
                }
            }

            // Flip screen overlay (shown when L2 held, not in cursor mode)
            if showFlipScreen {
                FlipScreenView(state: stateWatcher.state)
            }
        }
        .onReceive(closeSurfacePublisher) { notification in
            // When a surface closes (e.g., user types "exit"), close that session
            guard let surface = notification.object as? Ghostty.SurfaceView else {
                print("🔴 closeSurface: no surface in notification")
                return
            }
            let processAlive = notification.userInfo?["process_alive"] as? Bool ?? true
            print("🔴 closeSurface received: processAlive=\(processAlive), sessions=\(coordinator.activeSessions.count)")

            // Only auto-close if the process exited (not alive)
            if !processAlive {
                // Find which session this surface belongs to and close it
                if let index = coordinator.activeSessions.firstIndex(where: { $0.surfaceView === surface }) {
                    print("🔴 Closing session at index \(index)")
                    coordinator.closeSession(at: index)
                } else {
                    print("🔴 Surface not found in active sessions!")
                }
            }
        }
        .onAppear {
            // Start watching for state files matching this project
            stateWatcher.watchProject(path: project.path)
            setupFlipScreenBinding()
        }
        .onChange(of: project.path) { newPath in
            // Update watcher if project changes
            stateWatcher.watchProject(path: newPath)
        }
    }

    /// Set up Combine subscription to track L2 trigger state for flip screen
    private func setupFlipScreenBinding() {
        let controllerManager = GameControllerManager.shared
        flipScreenCancellable = controllerManager.$leftTriggerHeld
            .receive(on: DispatchQueue.main)
            .sink { held in
                // Only show flip screen if:
                // - L2 is held
                // - Not in cursor mode (L2 is mouse button in cursor mode)
                showFlipScreen = held && !controllerManager.cursorModeActive
            }
    }

    /// Current session ID for view identity
    private var currentSessionId: UUID? {
        guard coordinator.selectedSessionIndex < coordinator.activeSessions.count else { return nil }
        return coordinator.activeSessions[coordinator.selectedSessionIndex].id
    }

    /// Focus the terminal surface so user can type immediately
    private func focusTerminal(_ surfaceView: Ghostty.SurfaceView) {
        // Multiple attempts to ensure focus is grabbed after view transition
        for delay in [0.1, 0.3, 0.5] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                if let window = surfaceView.window {
                    window.makeFirstResponder(surfaceView)
                    print("🎯 Focused terminal (delay: \(delay))")
                }
            }
        }
    }

    @ViewBuilder
    private var terminalPane: some View {
        if let surfaceView = currentSurfaceView {
            // Use stored surface from session - .id() forces SwiftUI to swap views when session changes
            Ghostty.SurfaceWrapper(surfaceView: surfaceView)
                .id(currentSessionId)
                .onAppear {
                    focusTerminal(surfaceView)
                }
                .onChange(of: currentSessionId) { _ in
                    // Re-focus terminal when switching tabs
                    if let sv = currentSurfaceView {
                        focusTerminal(sv)
                    }
                }
        } else if let app = ghostty.app {
            // Fallback: create new surface (shouldn't happen normally)
            TerminalSurface(
                app: app,
                workingDirectory: project.path
            )
        } else {
            // Fallback if ghostty not ready
            Color.black
                .overlay(
                    Text("Initializing terminal...")
                        .foregroundColor(.gray)
                )
        }
    }
}

/// Wraps Ghostty.SurfaceView with project-specific configuration
struct TerminalSurface: View {
    let app: ghostty_app_t
    let workingDirectory: String

    @StateObject private var surfaceView: Ghostty.SurfaceView

    init(app: ghostty_app_t, workingDirectory: String) {
        self.app = app
        self.workingDirectory = workingDirectory

        // Create surface configuration
        var config = Ghostty.SurfaceConfiguration()
        config.workingDirectory = workingDirectory
        // Claude Code has slow startup for non-Apple terminals - this workaround fixes it
        config.environmentVariables["TERM_PROGRAM"] = "Apple_Terminal"
        config.initialInput = "exec claude -c\n"

        // Initialize surface view with config
        _surfaceView = StateObject(wrappedValue: Ghostty.SurfaceView(app, baseConfig: config))
    }

    var body: some View {
        Ghostty.SurfaceWrapper(surfaceView: surfaceView)
    }
}

/// Control panel with all interactive panels
struct ControlPanelView: View {
    let project: Project
    @ObservedObject var stateWatcher: SessionStateWatcher
    let onReturnToLauncher: () -> Void
    let onTeleport: (String) -> Void  // sessionId -> teleport to that session

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // TUI-style header with box drawing
            projectHeader

            // GSD stage banner (if GSD project)
            if let gsd = stateWatcher.state.gsd {
                GSDStatusBanner(gsd: gsd)
            }

            // Scrollable panels
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // GSD phases panel (shows phase hierarchy or "No GSD project")
                    GSDPhasesPanel(state: stateWatcher.state)

                    // Context panel (session context window)
                    ContextPanel(state: stateWatcher.state)

                    // Usage/Quota panel (weekly usage)
                    QuotaPanel(state: stateWatcher.state)

                    // Git branch panel
                    BranchPanel(state: stateWatcher.state)

                    // Todos panel
                    TodosPanel(state: stateWatcher.state)

                    // Git panel
                    GitPanel(state: stateWatcher.state)

                    // Skills panel
                    SkillsPanel(state: stateWatcher.state)

                    // Tasks panel (background tasks with teleport)
                    TasksPanel(
                        state: stateWatcher.state,
                        onOpenWeb: { task in
                            if let url = URL(string: task.webUrl) {
                                NSWorkspace.shared.open(url)
                            }
                        },
                        onTeleport: { task in
                            onTeleport(task.sessionId)
                        },
                        onArchive: { task in
                            TaskArchiveManager.shared.archiveTask(sessionId: task.sessionId)
                        }
                    )

                    // Stashed work panel (for auto-stash on teleport)
                    StashedWorkPanel(
                        projectPath: project.path,
                        onRestore: {
                            // Callback when user swaps stashed work back
                            // The panel handles the actual git operations
                        }
                    )

                    Spacer()
                }
                .padding(.vertical, 4)
            }

            // Version at bottom, centered
            Text(appVersion)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.orange)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 8)
        }
        .background(Color.black)
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "v\(version).\(build)"
    }

    private var projectHeader: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Project name line
            HStack(spacing: 0) {
                Text(project.name)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Spacer()
                Button {
                    onReturnToLauncher()
                } label: {
                    Text("[□]")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(.gray)
                }
                .buttonStyle(.plain)
                .help("Return to Launcher (Cmd+L)")
            }

            // Path line
            Text(shortPath)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)
                .lineLimit(1)

            // Divider after header
            Divider()
                .background(Color.gray.opacity(0.3))
                .padding(.top, 4)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
    }

    private var shortPath: String {
        let path = project.path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
}

// MARK: - Panel Components

struct ContextPanel: View {
    let state: SessionState

    var body: some View {
        HStack(spacing: 0) {
            Text("CTX  ")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)

            Text(asciiProgressBar(percent: contextPercent, width: 14))
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(contextColor)

            Text(String(format: " %3d%%", Int(contextPercent)))
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(contextColor)

            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
    }

    private var contextPercent: Double {
        return state.contextPercent ?? 0
    }

    private var contextColor: Color {
        if contextPercent > 80 { return .red }
        if contextPercent > 60 { return .orange }
        return .green
    }
}

struct QuotaPanel: View {
    let state: SessionState

    var body: some View {
        HStack(spacing: 0) {
            Text("WEEK ")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)

            Text(asciiProgressBar(percent: quotaPercent, width: 14))
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(quotaColor)

            Text(String(format: " %3d%%", Int(quotaPercent)))
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(quotaColor)

            if !resetDayString.isEmpty {
                Text("  til \(resetDayString)")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray)
            }

            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
    }

    private var quotaPercent: Double {
        return state.quotaPercent ?? 0
    }

    private var quotaColor: Color {
        if quotaPercent > 80 { return .red }
        if quotaPercent > 50 { return .orange }
        return .green
    }

    private var resetDayString: String {
        guard let isoString = state.quotaResetsAt, !isoString.isEmpty else {
            return ""
        }

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        var date = isoFormatter.date(from: isoString)
        if date == nil {
            isoFormatter.formatOptions = [.withInternetDateTime]
            date = isoFormatter.date(from: isoString)
        }

        guard let resetDate = date else {
            return ""
        }

        let displayFormatter = DateFormatter()
        displayFormatter.dateFormat = "EEE"
        displayFormatter.timeZone = TimeZone(identifier: "America/Los_Angeles")

        return displayFormatter.string(from: resetDate)
    }
}

struct TasksPanel: View {
    let state: SessionState
    let onOpenWeb: (SessionState.BackgroundTask) -> Void
    let onTeleport: (SessionState.BackgroundTask) -> Void
    let onArchive: (SessionState.BackgroundTask) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider()
                .background(Color.gray.opacity(0.3))
                .padding(.horizontal, 8)
                .padding(.vertical, 8)

            Text("AGENTS")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

            if let tasks = state.backgroundTasks, !tasks.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(tasks) { task in
                        TaskRow(task: task, onOpenWeb: onOpenWeb, onTeleport: onTeleport, onArchive: onArchive)
                    }
                }
                .padding(.bottom, 4)
            } else {
                Text(" (none)")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
            }
        }
    }
}

struct TaskRow: View {
    let task: SessionState.BackgroundTask
    let onOpenWeb: (SessionState.BackgroundTask) -> Void
    let onTeleport: (SessionState.BackgroundTask) -> Void
    let onArchive: (SessionState.BackgroundTask) -> Void

    var body: some View {
        HStack(spacing: 0) {
            // Status indicator (text-based)
            Text(task.isCompleted ? StatusChar.completed : StatusChar.running)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(task.isCompleted ? .green : .cyan)

            Text(" ")
                .font(.system(size: 17, design: .monospaced))

            Text(task.description)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.white)
                .lineLimit(1)

            Spacer()

            // Action buttons (text-based)
            HStack(spacing: 4) {
                Button { onOpenWeb(task) } label: {
                    Text("[w]")
                        .font(.system(size: 17, design: .monospaced))
                }
                .buttonStyle(.plain)
                .foregroundColor(.blue)

                Button { onTeleport(task) } label: {
                    Text("[→]")
                        .font(.system(size: 17, design: .monospaced))
                }
                .buttonStyle(.plain)
                .foregroundColor(.green)

                Button { onArchive(task) } label: {
                    Text("[x]")
                        .font(.system(size: 17, design: .monospaced))
                }
                .buttonStyle(.plain)
                .foregroundColor(.gray)
            }
        }
        .padding(.horizontal, 8)
    }
}

// MARK: - GSD Status Banner

/// GSD (Get Shit Done) workflow status header
/// Displays: Stage (ALL CAPS), Milestone, Up Next command
struct GSDStatusBanner: View {
    let gsd: SessionState.GSDState

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Line 1: Stage indicator (ALL CAPS, colored)
            Text(stageText)
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .foregroundColor(stageColor)

            // Line 2: Milestone name (if available)
            if let milestoneLine = milestoneDisplay {
                Text(milestoneLine)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Line 3: Up next command (if applicable)
            if let upNext = gsd.upNextCommand {
                Text("up next: \"\(upNext)\"")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.6))
            }

            // Separator (just spacing, no horizontal line per CONTEXT.md)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private var stageText: String {
        gsd.stage?.uppercased() ?? "UNKNOWN"
    }

    private var milestoneDisplay: String? {
        guard let milestone = gsd.milestone else { return nil }
        let phaseNum = gsd.phase ?? 1
        return "Milestone \(phaseNum): \(milestone.name)"
    }

    private var stageColor: Color {
        switch gsd.stage {
        case "Map": return Color(red: 0.6, green: 0.4, blue: 0.8)      // Muted purple
        case "Init": return Color(red: 0.4, green: 0.5, blue: 0.8)    // Muted blue
        case "Discuss": return Color(red: 0.4, green: 0.7, blue: 0.8) // Muted cyan
        case "Plan": return Color(red: 0.4, green: 0.7, blue: 0.5)    // Muted green
        case "Execute": return Color(red: 0.9, green: 0.6, blue: 0.3) // Muted orange
        case "Verify": return Color(red: 0.5, green: 0.8, blue: 0.7)  // Muted mint
        default: return .gray
        }
    }
}

// MARK: - Preview

#Preview {
    let coordinator = TerminautCoordinator.shared
    coordinator.showLauncher = false
    coordinator.activeProject = Project(name: "terminaut-ghostty", path: "/Users/pete/Projects/terminaut-ghostty")

    return TerminautRootView(coordinator: coordinator)
        .frame(width: 1600, height: 1000)
        .environmentObject(Ghostty.App())
}
