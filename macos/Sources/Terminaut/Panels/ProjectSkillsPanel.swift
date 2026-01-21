import SwiftUI

/// Shows project-specific commands, skills, agents, and tools
/// Only displays items with scope == "project"
struct ProjectSkillsPanel: View {
    let state: SessionState

    private var projectSkills: [SessionState.Skill] {
        (state.skills ?? []).filter { $0.isProject }
    }

    private var commands: [SessionState.Skill] {
        projectSkills.filter { $0.isCommand }.sorted { $0.name < $1.name }
    }

    private var skills: [SessionState.Skill] {
        projectSkills.filter { $0.isSkill }.sorted { $0.name < $1.name }
    }

    private var agents: [SessionState.Skill] {
        projectSkills.filter { $0.isAgent }.sorted { $0.name < $1.name }
    }

    private var tools: [SessionState.Skill] {
        projectSkills.filter { $0.isTool }.sorted { $0.name < $1.name }
    }

    private var hasContent: Bool {
        !commands.isEmpty || !skills.isEmpty || !agents.isEmpty || !tools.isEmpty
    }

    var body: some View {
        if hasContent {
            VStack(alignment: .leading, spacing: 16) {
                // Commands section (slash commands)
                if !commands.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("COMMANDS")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundColor(.gray)

                        ForEach(commands) { cmd in
                            HStack(spacing: 0) {
                                Text("/")
                                    .font(.system(size: 14, design: .monospaced))
                                    .foregroundColor(.gray)
                                Text(cmd.name)
                                    .font(.system(size: 14, design: .monospaced))
                                    .foregroundColor(.cyan)
                                Spacer()
                            }
                            .help(cmd.description ?? "")
                        }
                    }
                }

                // Skills section
                if !skills.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SKILLS")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundColor(.gray)

                        ForEach(skills) { skill in
                            HStack(spacing: 0) {
                                Text(skill.name)
                                    .font(.system(size: 14, design: .monospaced))
                                    .foregroundColor(.yellow)
                                Spacer()
                            }
                            .help(skill.description ?? "")
                        }
                    }
                }

                // Agents section
                if !agents.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("AGENTS")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundColor(.gray)

                        ForEach(agents) { agent in
                            HStack(spacing: 0) {
                                Text("@")
                                    .font(.system(size: 14, design: .monospaced))
                                    .foregroundColor(.gray)
                                Text(agent.name)
                                    .font(.system(size: 14, design: .monospaced))
                                    .foregroundColor(.purple)
                                Spacer()
                            }
                            .help(agent.description ?? "")
                        }
                    }
                }

                // Tools section
                if !tools.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TOOLS")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundColor(.gray)

                        ForEach(tools) { tool in
                            HStack(spacing: 0) {
                                Text(tool.name)
                                    .font(.system(size: 14, design: .monospaced))
                                    .foregroundColor(.orange)
                                Spacer()
                            }
                            .help(tool.description ?? "")
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
        }
    }
}

#Preview {
    let state = SessionState(
        skills: [
            .init(name: "prime", type: "command", scope: "project", origin: "custom", description: "Prime context"),
            .init(name: "ghostty-learn", type: "skill", scope: "project", origin: "custom", description: "Learn Ghostty"),
            .init(name: "ghostty-work", type: "skill", scope: "project", origin: "custom", description: "Work on Ghostty"),
            .init(name: "test-runner", type: "agent", scope: "project", origin: "custom", description: "Run tests"),
            .init(name: "git_status", type: "command", scope: "system", origin: "custom", description: "System command"),
        ]
    )

    return ProjectSkillsPanel(state: state)
        .frame(width: 300)
        .padding()
        .background(Color.black)
}
