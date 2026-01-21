import SwiftUI

/// Agents Pane for Flip Screen - Running and available agents
/// Shows background agents from ~/.terminaut/agents/, background tasks, and agent definitions
struct AgentsPane: View {
    let state: SessionState

    /// Running background agents (from ~/.terminaut/agents/)
    private var runningAgents: [SessionState.AgentStatus] {
        state.agents?.filter { $0.isRunning } ?? []
    }

    /// Completed background agents (from ~/.terminaut/agents/)
    private var completedAgents: [SessionState.AgentStatus] {
        state.agents?.filter { $0.isCompleted } ?? []
    }

    /// Failed background agents (from ~/.terminaut/agents/)
    private var failedAgents: [SessionState.AgentStatus] {
        state.agents?.filter { $0.isFailed } ?? []
    }

    /// Running background tasks (legacy format)
    private var runningTasks: [SessionState.BackgroundTask] {
        state.backgroundTasks?.filter { $0.isRunning } ?? []
    }

    /// Available agent definitions
    private var availableAgents: [SessionState.Skill] {
        state.skills?.filter { $0.isAgent } ?? []
    }

    /// Check if we have any content to show
    private var hasContent: Bool {
        !runningAgents.isEmpty || !completedAgents.isEmpty || !failedAgents.isEmpty ||
        !runningTasks.isEmpty || !availableAgents.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            Text("AGENTS")
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    // Running background agents (priority - show first)
                    if !runningAgents.isEmpty {
                        Text("RUNNING")
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundColor(.green)

                        ForEach(runningAgents) { agent in
                            BackgroundAgentRow(agent: agent)
                        }
                    }

                    // Running legacy tasks
                    if !runningTasks.isEmpty {
                        if !runningAgents.isEmpty {
                            Divider().background(Color.gray.opacity(0.3))
                        }

                        Text("TASKS")
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundColor(.cyan)

                        ForEach(runningTasks) { task in
                            AgentTaskRow(task: task, status: .running)
                        }
                    }

                    // Failed agents
                    if !failedAgents.isEmpty {
                        if !runningAgents.isEmpty || !runningTasks.isEmpty {
                            Divider().background(Color.gray.opacity(0.3))
                        }

                        Text("FAILED")
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundColor(.red)

                        ForEach(failedAgents) { agent in
                            BackgroundAgentRow(agent: agent)
                        }
                    }

                    // Completed agents
                    if !completedAgents.isEmpty {
                        if !runningAgents.isEmpty || !runningTasks.isEmpty || !failedAgents.isEmpty {
                            Divider().background(Color.gray.opacity(0.3))
                        }

                        Text("COMPLETED")
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundColor(.cyan)

                        ForEach(completedAgents) { agent in
                            BackgroundAgentRow(agent: agent)
                        }
                    }

                    // Available agent types
                    if !availableAgents.isEmpty {
                        if hasContent && (!runningAgents.isEmpty || !runningTasks.isEmpty || !completedAgents.isEmpty || !failedAgents.isEmpty) {
                            Divider().background(Color.gray.opacity(0.3))
                        }

                        Text("AVAILABLE")
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundColor(.gray)

                        ForEach(availableAgents) { agent in
                            AgentDefinitionRow(agent: agent)
                        }
                    }

                    // Empty state
                    if !hasContent {
                        Text("No agents")
                            .font(.system(size: 17, design: .monospaced))
                            .foregroundColor(.gray.opacity(0.5))
                            .italic()
                    }
                }
            }

            Spacer()
        }
        .padding(16)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Background Agent Row (new format from ~/.terminaut/agents/)

private struct BackgroundAgentRow: View {
    let agent: SessionState.AgentStatus

    private var statusColor: Color {
        switch agent.status {
        case "running": return .green
        case "completed": return .cyan
        case "failed": return .red
        case "paused": return .yellow
        default: return .gray
        }
    }

    private var statusIcon: String {
        switch agent.status {
        case "running": return "●"
        case "completed": return "✓"
        case "failed": return "✗"
        case "paused": return "⏸"
        default: return "○"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            // Header: status + description
            HStack(spacing: 8) {
                Text(statusIcon)
                    .font(.system(size: 16, design: .monospaced))
                    .foregroundColor(statusColor)

                Text(agent.description)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.white)
                    .lineLimit(2)

                Spacer()
            }

            // Progress bar if progress is available (e.g., "3/5")
            if let progress = agent.progress {
                HStack(spacing: 10) {
                    // Parse progress like "3/5"
                    if let (current, total) = parseProgress(progress) {
                        // Progress bar
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(height: 5)

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(statusColor)
                                    .frame(width: geometry.size.width * CGFloat(current) / CGFloat(total), height: 5)
                            }
                        }
                        .frame(height: 5)
                    }

                    Text(progress)
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(statusColor)
                }
            }

            // Current task
            if let currentTask = agent.currentTask, agent.isRunning {
                Text(currentTask)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray)
                    .lineLimit(1)
            }

            // Error message for failed agents
            if let error = agent.error, agent.isFailed {
                Text(error)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.red.opacity(0.8))
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(statusColor.opacity(0.1))
        )
    }

    /// Parse progress string like "3/5" into (current, total)
    private func parseProgress(_ progress: String) -> (Int, Int)? {
        let parts = progress.split(separator: "/")
        guard parts.count == 2,
              let current = Int(parts[0].trimmingCharacters(in: .whitespaces)),
              let total = Int(parts[1].trimmingCharacters(in: .whitespaces)),
              total > 0 else {
            return nil
        }
        return (current, total)
    }
}

// MARK: - Agent Task Row (legacy format)

private enum AgentTaskStatus {
    case running
    case completed
}

private struct AgentTaskRow: View {
    let task: SessionState.BackgroundTask
    let status: AgentTaskStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                // Status indicator
                Text(status == .running ? "●" : "✓")
                    .font(.system(size: 16, design: .monospaced))
                    .foregroundColor(status == .running ? .cyan : .green)

                Text(task.description)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Spacer()
            }

            // Started time if available
            if let startedAt = task.startedAt {
                Text("Started: \(startedAt)")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.6))
            }
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(status == .running ? Color.cyan.opacity(0.1) : Color.green.opacity(0.05))
        )
    }
}

// MARK: - Agent Definition Row

private struct AgentDefinitionRow: View {
    let agent: SessionState.Skill

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                Text(agent.name)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.purple)

                Text(agent.isProject ? "(project)" : "(system)")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.5))

                Spacer()
            }

            if let description = agent.description {
                Text(description)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.purple.opacity(0.05))
        )
    }
}

// MARK: - Preview

#Preview {
    let state = SessionState(
        backgroundTasks: [
            .init(sessionId: "abc123", description: "Running tests", webUrl: "https://claude.ai/chat/abc123", status: "running", startedAt: "2 mins ago"),
        ],
        skills: [
            .init(name: "test-runner", type: "agent", scope: "system", origin: "custom", description: "Runs test suite and reports results"),
            .init(name: "code-reviewer", type: "agent", scope: "project", origin: "custom", description: "Reviews code changes"),
            .init(name: "commit", type: "command", scope: "system", origin: "custom", description: nil),  // Should be filtered out
        ],
        agents: [
            .init(agentId: "agent-1", project: "~/Projects/my-app", description: "Implementing user authentication", status: "running", progress: "3/5", currentTask: "Writing login form", startedAt: "2026-01-20T10:00:00Z", completedAt: nil, error: nil),
            .init(agentId: "agent-2", project: "~/Projects/my-app", description: "Setting up database schema", status: "completed", progress: "5/5", currentTask: nil, startedAt: "2026-01-20T09:00:00Z", completedAt: "2026-01-20T09:30:00Z", error: nil),
            .init(agentId: "agent-3", project: "~/Projects/my-app", description: "API integration", status: "failed", progress: "2/4", currentTask: nil, startedAt: "2026-01-20T08:00:00Z", completedAt: "2026-01-20T08:15:00Z", error: "Connection timeout to external API"),
        ]
    )

    return AgentsPane(state: state)
        .frame(width: 400, height: 600)
        .background(Color.black)
}
