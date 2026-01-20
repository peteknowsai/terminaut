import SwiftUI
import AppKit
import Combine

/// Game-style full-screen project launcher
struct LauncherView: View {
    @ObservedObject var projectStore: ProjectStore
    @ObservedObject var controllerManager = GameControllerManager.shared
    @StateObject private var statsService = ProjectStatsService.shared
    @State private var displaySelectedIndex: Int = 0
    @FocusState private var isFocused: Bool
    @State private var keyboardViewId: UUID = UUID()

    /// Session picker state
    @State private var showSessionPicker: Bool = false
    @State private var sessionPickerProject: Project? = nil
    @State private var sessionsForPicker: [ClaudeSession] = []

    /// Controller event subscriptions
    @State private var controllerCancellables = Set<AnyCancellable>()

    /// Ignore controller input briefly after appearing (prevents stale events)
    @State private var ignoreControllerInput: Bool = true

    /// Track B button presses for double-tap restart
    @State private var lastBPressTime: Date?
    private let doubleTapThreshold: TimeInterval = 0.4

    /// Active session project IDs in activation order (first activated = first in array)
    var activeProjectIdsOrdered: [UUID] = []

    var onSelect: (Project) -> Void
    var onFreshSession: ((Project) -> Void)? = nil
    var onResumeSession: ((Project, String) -> Void)? = nil
    var onOpenSettings: (() -> Void)? = nil

    /// Set for quick lookup
    private var activeProjectIds: Set<UUID> {
        Set(activeProjectIdsOrdered)
    }

    /// Projects sorted with active sessions at top, then by lastOpened timestamp
    private var sortedProjects: [Project] {
        let projects = projectStore.projects
        let projectsById = Dictionary(uniqueKeysWithValues: projects.map { ($0.id, $0) })

        // Active projects in activation order
        let active = activeProjectIdsOrdered.compactMap { projectsById[$0] }

        // Inactive projects sorted by lastOpened (most recent first), then alphabetically
        let inactive = projects
            .filter { !activeProjectIds.contains($0.id) }
            .sorted { p1, p2 in
                // First sort by lastOpened descending (most recent first)
                if let d1 = p1.lastOpened, let d2 = p2.lastOpened {
                    return d1 > d2
                }
                // Projects with lastOpened come before those without
                if p1.lastOpened != nil { return true }
                if p2.lastOpened != nil { return false }
                // Fall back to alphabetical for projects never opened
                return p1.name.localizedCaseInsensitiveCompare(p2.name) == .orderedAscending
            }

        return active + inactive
    }

    private var filteredProjects: [Project] {
        sortedProjects
    }

    // Fixed 4 columns for wider cards (280px each)
    private let columnCount = 4
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 20), count: columnCount)
    }

    var body: some View {
        ZStack {
            // Dark background
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Project grid
                ScrollView {
                    if filteredProjects.isEmpty {
                        emptyStateView
                    } else {
                        LazyVGrid(columns: columns, spacing: 20) {
                            ForEach(Array(filteredProjects.enumerated()), id: \.element.id) { index, project in
                                ProjectTile(
                                    project: project,
                                    isSelected: index == displaySelectedIndex,
                                    isActive: activeProjectIds.contains(project.id),
                                    stats: statsService.stats(for: project.path)
                                )
                                .onTapGesture {
                                    displaySelectedIndex = index
                                    onSelect(project)
                                }
                            }

                            // Add new project tile
                            AddProjectTile()
                                .onTapGesture {
                                    // TODO: Show folder picker
                                }
                        }
                        .padding(40)
                    }
                }

                // Footer with controls
                footerView
            }
        }
        .focused($isFocused)
        .onAppear {
            isFocused = true
            // Force keyboard handler to recreate and regain focus
            keyboardViewId = UUID()
            // Also try after a delay to ensure terminal has released focus
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                keyboardViewId = UUID()
            }

            // Ignore controller input briefly to prevent stale events from triggering
            ignoreControllerInput = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                ignoreControllerInput = false
            }

            // Start controller discovery
            controllerManager.start()
            setupControllerBindings()

            // Start refreshing project stats
            statsService.startRefreshing(interval: 10)
        }
        .onDisappear {
            controllerCancellables.removeAll()
            statsService.stopRefreshing()
        }
        .background(KeyboardHandlerView { event in
            handleKeyEvent(event)
        }.id(keyboardViewId))
        .overlay {
            if showSessionPicker, let project = sessionPickerProject {
                SessionPickerView(
                    project: project,
                    sessions: sessionsForPicker,
                    onSelect: { session in
                        showSessionPicker = false
                        if let session = session {
                            onResumeSession?(project, session.id)
                        }
                        // Restore keyboard focus to launcher
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            keyboardViewId = UUID()
                        }
                    },
                    onNewSession: {
                        showSessionPicker = false
                        onFreshSession?(project)
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showSessionPicker)
    }

    // MARK: - Subviews

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "folder.badge.questionmark")
                .font(.system(size: 64))
                .foregroundColor(.gray)

            Text("No projects found")
                .font(.system(size: 24, weight: .medium))
                .foregroundColor(.gray)

            Text("Add a project or scan your ~/Projects folder")
                .font(.system(size: 14))
                .foregroundColor(.gray.opacity(0.7))

            Button("Scan for Projects") {
                projectStore.scanForProjects()
            }
            .buttonStyle(.bordered)
        }
        .padding(60)
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "Terminaut v\(version).\(build)"
    }

    private var footerView: some View {
        HStack {
            // Left: Version + controller status
            HStack(spacing: 12) {
                Text(appVersion)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.orange)

                if controllerManager.isConnected {
                    HStack(spacing: 4) {
                        Image(systemName: "gamecontroller.fill")
                            .foregroundColor(.green)
                        Text(controllerManager.controllerName)
                            .foregroundColor(.green)
                    }
                    .font(.system(size: 11, design: .monospaced))
                }
            }

            Spacer()

            // Center: Control hints (show controller buttons if connected)
            if controllerManager.isConnected {
                HStack(spacing: 24) {
                    controlHint(key: "D-Pad", action: "Navigate")
                    controlHint(key: "A", action: "Continue")
                    controlHint(key: "X", action: "New")
                    controlHint(key: "Y", action: "Sessions")
                    controlHint(key: "Start", action: "Settings")
                    controlHint(key: "B", action: "Quit")
                }
            } else {
                HStack(spacing: 24) {
                    controlHint(key: "Arrows", action: "Navigate")
                    controlHint(key: "Enter", action: "Continue")
                    controlHint(key: "N", action: "New")
                    controlHint(key: "S", action: "Sessions")
                    controlHint(key: "Cmd+,", action: "Settings")
                    controlHint(key: "Esc", action: "Quit")
                }
            }

            Spacer()

            // Right: Balance spacer
            Text(appVersion)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.clear)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.05))
    }

    private func controlHint(key: String, action: String) -> some View {
        HStack(spacing: 8) {
            Text(key)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.2))
                .cornerRadius(4)

            Text(action)
                .font(.system(size: 12))
                .foregroundColor(.gray)
        }
    }

    // MARK: - Controller Handling

    private func setupControllerBindings() {
        let projects = filteredProjects

        // Handle D-pad and thumbstick directions
        controllerManager.$lastDirection
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [self] direction in
                guard !ignoreControllerInput else { return }
                guard !showSessionPicker else { return }
                let projects = filteredProjects
                guard !projects.isEmpty else { return }

                switch direction {
                case .up:
                    moveVertical(by: -1, in: projects)
                case .down:
                    moveVertical(by: 1, in: projects)
                case .left:
                    moveHorizontal(by: -1, in: projects)
                case .right:
                    moveHorizontal(by: 1, in: projects)
                }
            }
            .store(in: &controllerCancellables)

        // Handle button presses
        controllerManager.$lastButtonPress
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [self] button in
                guard !ignoreControllerInput else { return }
                let projects = filteredProjects
                guard !projects.isEmpty else { return }

                switch button {
                case .a:
                    // A = Confirm (Enter)
                    if displaySelectedIndex < projects.count {
                        onSelect(projects[displaySelectedIndex])
                    }
                case .b:
                    // BB double-tap = restart app
                    let now = Date()
                    if let lastPress = lastBPressTime,
                       now.timeIntervalSince(lastPress) < doubleTapThreshold {
                        print("🎮 BB double-tap: restarting")
                        restartApp()
                        lastBPressTime = nil
                    } else {
                        lastBPressTime = now
                    }
                case .x:
                    // X = New session (N key)
                    if displaySelectedIndex < projects.count {
                        onFreshSession?(projects[displaySelectedIndex])
                    }
                case .y:
                    // Y = Sessions list (S key)
                    if displaySelectedIndex < projects.count {
                        showSessionPickerForProject(projects[displaySelectedIndex])
                    }
                case .leftBumper:
                    // L = Previous tab
                    TerminautCoordinator.shared.previousSession()
                case .rightBumper:
                    // R = Next tab
                    TerminautCoordinator.shared.nextSession()
                case .start:
                    // Start = Open Settings
                    onOpenSettings?()
                case .select:
                    // Select = Options (return to launcher if in session)
                    TerminautCoordinator.shared.returnToLauncher()
                case .leftPaddle, .rightPaddle, .leftStickClick, .rightStickClick:
                    // Handled by coordinator
                    break
                }
            }
            .store(in: &controllerCancellables)
    }

    // MARK: - Keyboard Handling

    private func handleKeyEvent(_ event: NSEvent) -> Bool {
        // Don't handle events when session picker is showing
        guard !showSessionPicker else { return false }

        let projects = filteredProjects
        guard !projects.isEmpty else { return false }

        switch event.keyCode {
        case 126: // Up arrow
            moveVertical(by: -1, in: projects)
            return true
        case 125: // Down arrow
            moveVertical(by: 1, in: projects)
            return true
        case 123: // Left arrow
            moveHorizontal(by: -1, in: projects)
            return true
        case 124: // Right arrow
            moveHorizontal(by: 1, in: projects)
            return true
        case 36: // Return/Enter
            if displaySelectedIndex < projects.count {
                onSelect(projects[displaySelectedIndex])
            }
            return true
        case 45: // N key - new fresh session
            if event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty {
                if displaySelectedIndex < projects.count {
                    onFreshSession?(projects[displaySelectedIndex])
                }
                return true
            }
            return false
        case 1: // S key - show session picker
            if event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty {
                if displaySelectedIndex < projects.count {
                    showSessionPickerForProject(projects[displaySelectedIndex])
                }
                return true
            }
            return false
        case 43: // Comma key - settings (Cmd+,)
            if event.modifierFlags.contains(.command) {
                onOpenSettings?()
                return true
            }
            return false
        case 15: // R key - rescan (Cmd+R) or restart (Cmd+Shift+R)
            if event.modifierFlags.contains(.command) {
                if event.modifierFlags.contains(.shift) {
                    restartApp()
                } else {
                    rescanProjects()
                }
                return true
            }
            return false
        default:
            return false
        }
    }

    private func rescanProjects() {
        print("🔄 Rescanning projects...")
        projectStore.scanForProjects()
    }

    private func restartApp() {
        // Get the path to the current app bundle
        guard let appPath = Bundle.main.bundlePath as String? else { return }

        // Launch a new instance after a short delay, then force quit (no dialog)
        let task = Process()
        task.launchPath = "/bin/sh"
        task.arguments = ["-c", "sleep 0.5 && open \"\(appPath)\""]
        try? task.run()

        // Force quit without any confirmation dialog
        exit(0)
    }

    private func showSessionPickerForProject(_ project: Project) {
        sessionPickerProject = project
        sessionsForPicker = SessionStore.shared.getSessions(for: project.path)
        showSessionPicker = true
    }

    private func moveVertical(by rowDelta: Int, in projects: [Project]) {
        let totalRows = (projects.count + columnCount - 1) / columnCount
        let currentRow = displaySelectedIndex / columnCount
        let currentCol = displaySelectedIndex % columnCount

        var targetRow = currentRow + rowDelta

        if targetRow < 0 {
            targetRow = totalRows - 1
            var targetIndex = targetRow * columnCount + currentCol
            while targetIndex >= projects.count && targetRow > 0 {
                targetRow -= 1
                targetIndex = targetRow * columnCount + currentCol
            }
            displaySelectedIndex = min(targetIndex, projects.count - 1)
        } else if targetRow >= totalRows {
            displaySelectedIndex = currentCol
        } else {
            let targetIndex = targetRow * columnCount + currentCol
            if targetIndex < projects.count {
                displaySelectedIndex = targetIndex
            } else {
                displaySelectedIndex = currentCol
            }
        }
    }

    private func moveHorizontal(by colDelta: Int, in projects: [Project]) {
        let newIndex = displaySelectedIndex + colDelta
        if newIndex < 0 {
            displaySelectedIndex = max(0, displaySelectedIndex - 1)
        } else if newIndex >= projects.count {
            displaySelectedIndex = 0
        } else {
            displaySelectedIndex = newIndex
        }
    }
}

/// NSViewRepresentable that captures keyboard events
struct KeyboardHandlerView: NSViewRepresentable {
    var onKeyDown: (NSEvent) -> Bool

    func makeNSView(context: Context) -> KeyboardCapturingView {
        let view = KeyboardCapturingView()
        view.onKeyDown = onKeyDown
        // Immediately try to become first responder
        DispatchQueue.main.async {
            view.window?.makeFirstResponder(view)
        }
        return view
    }

    func updateNSView(_ nsView: KeyboardCapturingView, context: Context) {
        nsView.onKeyDown = onKeyDown
        // Aggressively grab focus with multiple attempts
        DispatchQueue.main.async {
            nsView.window?.makeFirstResponder(nsView)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            nsView.window?.makeFirstResponder(nsView)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            nsView.window?.makeFirstResponder(nsView)
        }
    }

    class KeyboardCapturingView: NSView {
        var onKeyDown: ((NSEvent) -> Bool)?

        override var acceptsFirstResponder: Bool { true }
        override var canBecomeKeyView: Bool { true }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            // Become first responder when added to window
            DispatchQueue.main.async { [weak self] in
                self?.window?.makeFirstResponder(self)
            }
        }

        override func keyDown(with event: NSEvent) {
            if let handler = onKeyDown, handler(event) {
                return
            }
            super.keyDown(with: event)
        }
    }
}

/// Individual project tile in the grid with split layout (graphic + stats)
struct ProjectTile: View {
    let project: Project
    let isSelected: Bool
    var isActive: Bool = false
    var stats: ProjectStats? = nil

    private var displayName: String {
        project.name
    }

    private var lastOpenedText: String? {
        guard let lastOpened = project.lastOpened else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: lastOpened, relativeTo: Date())
    }

    /// Load project graphic from disk
    private var projectImage: NSImage? {
        guard let graphicPath = project.graphicPath,
              FileManager.default.fileExists(atPath: graphicPath) else { return nil }
        return NSImage(contentsOfFile: graphicPath)
    }

    var body: some View {
        HStack(spacing: 0) {
            // Left: Graphic area
            graphicView
                .frame(width: 120, height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )

            // Right: Stats area
            VStack(alignment: .leading, spacing: 6) {
                // Project name
                Text(displayName)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .lineLimit(2)

                Spacer()

                // Stats row (commits + tools this week)
                if let commits = stats?.commitsThisWeek, commits > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 10))
                            .foregroundColor(.cyan.opacity(0.8))
                        Text("\(commits) commits")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.cyan.opacity(0.8))
                    }
                }

                if let tools = stats?.toolCallCount, tools > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "wrench.and.screwdriver")
                            .font(.system(size: 10))
                            .foregroundColor(.orange.opacity(0.8))
                        Text("\(tools) tools")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.orange.opacity(0.8))
                    }
                }

                Spacer()

                // Last opened time or Active label
                if isActive {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                        Text("ACTIVE")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                    }
                } else if let lastOpenedText = lastOpenedText {
                    Text(lastOpenedText)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 280, height: 120)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .stroke(borderColor, lineWidth: isActive ? 2 : (isSelected ? 2 : 0))
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(tileBackgroundColor)
                )
        )
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }

    /// Graphic view - shows image if available, otherwise placeholder
    @ViewBuilder
    private var graphicView: some View {
        if let image = projectImage {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            // Retro placeholder with scanline effect
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [
                        placeholderColor.opacity(0.3),
                        placeholderColor.opacity(0.1)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // Grid pattern
                GeometryReader { geo in
                    Path { path in
                        let step: CGFloat = 10
                        // Vertical lines
                        for x in stride(from: 0, to: geo.size.width, by: step) {
                            path.move(to: CGPoint(x: x, y: 0))
                            path.addLine(to: CGPoint(x: x, y: geo.size.height))
                        }
                        // Horizontal lines
                        for y in stride(from: 0, to: geo.size.height, by: step) {
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: geo.size.width, y: y))
                        }
                    }
                    .stroke(placeholderColor.opacity(0.2), lineWidth: 0.5)
                }

                // Project initial
                Text(String(displayName.prefix(1)).uppercased())
                    .font(.system(size: 48, weight: .bold, design: .monospaced))
                    .foregroundColor(placeholderColor.opacity(0.6))

                // Scanline overlay
                VStack(spacing: 2) {
                    ForEach(0..<30, id: \.self) { _ in
                        Rectangle()
                            .fill(Color.black.opacity(0.1))
                            .frame(height: 1)
                        Spacer()
                            .frame(height: 3)
                    }
                }
            }
        }
    }

    private var placeholderColor: Color {
        if isSelected { return .cyan }
        if isActive { return .green }
        return .purple
    }

    private var borderColor: Color {
        if isSelected { return .cyan }
        if isActive { return .green.opacity(0.5) }
        return .clear
    }

    private var tileBackgroundColor: Color {
        if isActive { return Color.green.opacity(0.05) }
        return Color.white.opacity(0.05)
    }
}

/// Add new project tile (matches ProjectTile dimensions)
struct AddProjectTile: View {
    var body: some View {
        HStack(spacing: 0) {
            // Left: Dashed rectangle placeholder
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.white.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [8]))

                Image(systemName: "plus")
                    .font(.system(size: 36))
                    .foregroundColor(.gray)
            }
            .frame(width: 120, height: 120)

            // Right: Label
            VStack(alignment: .leading, spacing: 8) {
                Text("Add Project")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(.gray)

                Text("Open folder picker")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.6))
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 280, height: 120)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.02))
        )
    }
}

#Preview {
    LauncherView(
        projectStore: ProjectStore.shared,
        onSelect: { project in
            print("Selected: \(project.name)")
        },
        onFreshSession: { project in
            print("Fresh session: \(project.name)")
        },
        onResumeSession: { project, sessionId in
            print("Resume \(sessionId) in \(project.name)")
        },
        onOpenSettings: {
            print("Open settings")
        }
    )
    .frame(width: 1200, height: 800)
}
