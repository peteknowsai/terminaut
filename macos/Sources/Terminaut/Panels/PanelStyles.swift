import SwiftUI

// MARK: - TUI-Style Panel Components

/// Box-drawing characters for terminal aesthetic
enum BoxDraw {
    static let horizontal = "─"
    static let vertical = "│"
    static let topLeft = "┌"
    static let topRight = "┐"
    static let bottomLeft = "└"
    static let bottomRight = "┘"
    static let teeRight = "├"
    static let teeLeft = "┤"
}

/// ASCII progress bar: [████████░░░░░░░░]
func asciiProgressBar(percent: Double, width: Int = 20) -> String {
    let clamped = max(0, min(100, percent))
    let filled = Int(clamped / 100.0 * Double(width))
    let empty = width - filled
    return "[" + String(repeating: "█", count: filled) + String(repeating: "░", count: empty) + "]"
}

/// Status indicator characters
enum StatusChar {
    static let completed = "[✓]"
    static let inProgress = "[>]"
    static let pending = "[ ]"
    static let running = "[●]"
}

/// TUI section separator
func tuiSeparator() -> some View {
    Text(String(repeating: BoxDraw.horizontal, count: 44))
        .font(.system(size: 17, design: .monospaced))
        .foregroundColor(.gray.opacity(0.4))
}

/// Panel header (legacy, for unused panels)
func panelHeader(_ title: String) -> some View {
    Text(title)
        .font(.system(size: 17, design: .monospaced))
        .foregroundColor(.gray)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
}

/// Empty background (transparent)
var panelBackground: some View {
    Color.clear
}

// MARK: - Panel Container

/// Container for all dashboard panels
struct DashboardPanel: View {
    @ObservedObject var stateWatcher: SessionStateWatcher

    var body: some View {
        VStack(spacing: 0) {
            ConnectionBanner(isConnected: stateWatcher.isConnected)

            // Project name + path
            ProjectHeaderPanel(state: stateWatcher.state)
            tuiSeparator()
                .padding(.vertical, 8)

            // CTX + WEEK bars
            VitalsPanel(state: stateWatcher.state)
            tuiSeparator()
                .padding(.vertical, 8)

            // Git details (branch, uncommitted, ahead, behind)
            GitDetailsPanel(state: stateWatcher.state)
            tuiSeparator()
                .padding(.vertical, 8)

            // GSD section (Stage, Milestone, Phases)
            GSDStatusPanel(state: stateWatcher.state)
            GSDPhasesPanel(state: stateWatcher.state)
            tuiSeparator()
                .padding(.vertical, 8)

            // PRs
            GitPanel(state: stateWatcher.state)

            // Background agents
            BackgroundAgentsPanel(state: stateWatcher.state)

            Spacer()
        }
        .padding(12)
        .background(Color.black.opacity(0.3))
    }
}

// MARK: - Preview

#Preview {
    let watcher = SessionStateWatcher()
    // Set some sample data for preview
    watcher.state = SessionState(
        model: "Claude Opus 4.5",
        version: "v2.0.76",
        cwd: "/Users/pete/Projects/terminaut",
        contextPercent: 45.0,
        quotaPercent: 12.0,
        gitBranch: "main",
        gitUncommitted: 3,
        gitAhead: 1,
        gitBehind: 0,
        currentTool: nil,
        todos: [
            .init(content: "Build Ghostty with Zig", status: "completed", activeForm: nil),
            .init(content: "Add Launcher view", status: "in_progress", activeForm: "Adding Launcher view"),
            .init(content: "Add Dashboard sidebar", status: "pending", activeForm: nil),
        ],
        timestamp: Date()
    )

    return DashboardPanel(stateWatcher: watcher)
        .frame(width: 280, height: 600)
        .background(Color.black)
}
