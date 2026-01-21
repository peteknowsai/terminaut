import SwiftUI

/// Full-screen dashboard accessible via L2 hold
/// Shows 3 panes: GSD, Extensions (commands/skills/agents), Background Agents
struct FlipScreenView: View {
    let state: SessionState

    var body: some View {
        GeometryReader { geometry in
            let spacing: CGFloat = 16
            let padding: CGFloat = 40
            let availableWidth = geometry.size.width - (padding * 2) - (spacing * 2)
            let paneWidth = availableWidth / 3

            HStack(alignment: .top, spacing: spacing) {
                // Pane 1: GSD (Roadmap, Current Feature, Debug/Quick)
                GSDPane(state: state)
                    .frame(width: paneWidth)

                // Pane 2: Extensions (Commands, Skills, Agents - organized by project/system)
                CommandsPane(state: state)
                    .frame(width: paneWidth)

                // Pane 3: Background Agents (Running agents)
                AgentsPane(state: state)
                    .frame(width: paneWidth)
            }
            .padding(padding)
        }
        .background(Color.black.ignoresSafeArea())
    }
}

// MARK: - Preview

#Preview {
    let sampleState = SessionState(
        projectName: "terminaut-ghostty",
        backgroundTasks: [
            .init(sessionId: "abc123", description: "Running tests", webUrl: "https://claude.ai/chat/abc123", status: "running", startedAt: "2 mins ago"),
        ],
        skills: [
            .init(name: "commit", type: "command", scope: "system", origin: "custom", description: "Create a git commit"),
            .init(name: "review-pr", type: "command", scope: "system", origin: "custom", description: "Review a pull request"),
            .init(name: "prime", type: "command", scope: "project", origin: "custom", description: "Load project context"),
            .init(name: "test-runner", type: "agent", scope: "system", origin: "custom", description: "Run test suite"),
            .init(name: "skill-creator", type: "skill", scope: "system", origin: "custom", description: "Guide for creating skills"),
            .init(name: "ghostty-work", type: "skill", scope: "project", origin: "custom", description: "Ghostty dev workflow"),
            .init(name: "Read", type: "tool", scope: "system", origin: "builtin", description: "Read files"),
            .init(name: "Bash", type: "tool", scope: "system", origin: "builtin", description: "Run shell commands"),
        ],
        gsd: .init(
            features: [
                .init(name: "User Authentication", status: "complete", size: "medium"),
                .init(name: "Dashboard Layout", status: "complete", size: "small"),
                .init(name: "Activity Feed", status: "in_progress", size: "medium"),
                .init(name: "Notifications", status: "pending", size: "large"),
                .init(name: "Settings Page", status: "pending", size: "small"),
            ],
            featuresComplete: 2,
            featuresTotal: 5,
            currentFeature: .init(
                name: "Activity Feed",
                size: "medium",
                steps: [
                    .init(name: "Create component", complete: true),
                    .init(name: "Add API endpoint", complete: true),
                    .init(name: "Wire up to store", complete: false),
                    .init(name: "Add tests", complete: false),
                ],
                currentStep: 3,
                totalSteps: 4
            ),
            currentDebug: nil,
            currentQuick: nil,
            activeDebugSessions: 0,
            activeQuickTasks: 0,
            mode: "feature",
            parseError: nil
        )
    )

    FlipScreenView(state: sampleState)
        .frame(width: 1600, height: 900)
}
