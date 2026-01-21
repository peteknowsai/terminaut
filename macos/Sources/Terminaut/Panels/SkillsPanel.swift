import SwiftUI

/// Shows available commands, skills, and agents in separate sections
struct SkillsPanel: View {
    let state: SessionState

    private var commands: [SessionState.Skill] {
        (state.skills ?? []).filter { $0.isCommand }.sorted { a, b in
            if a.isProject != b.isProject { return a.isProject }
            return a.name < b.name
        }
    }

    private var skills: [SessionState.Skill] {
        (state.skills ?? []).filter { $0.isSkill }.sorted { a, b in
            if a.isProject != b.isProject { return a.isProject }
            return a.name < b.name
        }
    }

    private var agents: [SessionState.Skill] {
        (state.skills ?? []).filter { $0.isAgent }.sorted { a, b in
            if a.isProject != b.isProject { return a.isProject }
            return a.name < b.name
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Commands section
            if !commands.isEmpty {
                sectionHeader("COMMANDS")
                ForEach(commands) { cmd in
                    commandRow(cmd)
                }
            }

            // Skills section
            if !skills.isEmpty {
                sectionHeader("SKILLS")
                ForEach(skills) { skill in
                    skillRow(skill)
                }
            }

            // Agents section
            if !agents.isEmpty {
                sectionHeader("AGENTS")
                ForEach(agents) { agent in
                    agentRow(agent)
                }
            }
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider()
                .background(Color.gray.opacity(0.3))
                .padding(.horizontal, 8)
                .padding(.vertical, 8)

            Text(title)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
        }
    }

    // MARK: - Command Row

    private func commandRow(_ cmd: SessionState.Skill) -> some View {
        HStack(alignment: .top, spacing: 0) {
            // Used indicator
            if isUsed(cmd.name) {
                Text(StatusChar.completed)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.green)
            } else {
                Text("   ")
                    .font(.system(size: 17, design: .monospaced))
            }

            Text(" /")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)

            Text(cmd.name)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.cyan)

            scopeIndicator(cmd)
            Spacer()
        }
        .padding(.horizontal, 8)
        .help(cmd.description ?? "")
    }

    // MARK: - Skill Row

    private func skillRow(_ skill: SessionState.Skill) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text("    ")
                .font(.system(size: 17, design: .monospaced))

            Text(skill.name)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.yellow)

            scopeIndicator(skill)
            Spacer()
        }
        .padding(.horizontal, 8)
        .help(skill.description ?? "")
    }

    // MARK: - Agent Row

    private func agentRow(_ agent: SessionState.Skill) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text("   @")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)

            Text(agent.name)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.purple)

            scopeIndicator(agent)
            Spacer()
        }
        .padding(.horizontal, 8)
        .help(agent.description ?? "")
    }

    // MARK: - Helpers

    private func scopeIndicator(_ item: SessionState.Skill) -> some View {
        Text(" [\(item.isProject ? "P" : "S")]")
            .font(.system(size: 17, design: .monospaced))
            .foregroundColor(.gray)
    }

    private func isUsed(_ name: String) -> Bool {
        guard let usedCommands = state.usedCommands else { return false }
        return usedCommands.contains(name)
    }
}

// MARK: - Preview

#Preview {
    let state = SessionState(
        skills: [
            .init(name: "prime", type: "command", scope: "project", origin: "custom", description: "Prime context for project"),
            .init(name: "git_status", type: "command", scope: "system", origin: "custom", description: "Show git status"),
            .init(name: "ghostty-learn", type: "skill", scope: "project", origin: "custom", description: "Learn about Ghostty"),
            .init(name: "skill-creator", type: "skill", scope: "system", origin: "custom", description: "Create new skills"),
            .init(name: "test-runner", type: "agent", scope: "system", origin: "custom", description: "Run tests"),
        ],
        usedCommands: ["prime"]
    )

    return SkillsPanel(state: state)
        .frame(width: 300)
        .background(Color.black)
}
