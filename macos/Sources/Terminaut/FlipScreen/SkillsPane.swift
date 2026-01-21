import SwiftUI

/// Skills Pane for Flip Screen - Available skills for this project
/// Shows skills from .claude/skills/ (both system and project)
struct SkillsPane: View {
    let state: SessionState

    /// Filter to only show skills (not commands or agents)
    private var skills: [SessionState.Skill] {
        state.skills?.filter { $0.isSkill } ?? []
    }

    /// Project-level skills
    private var projectSkills: [SessionState.Skill] {
        skills.filter { $0.isProject }
    }

    /// System-level skills
    private var systemSkills: [SessionState.Skill] {
        skills.filter { $0.isSystem }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            Text("SKILLS")
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            if skills.isEmpty {
                Text("No skills defined")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.5))
                    .italic()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        // Project skills first
                        if !projectSkills.isEmpty {
                            Text("PROJECT")
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundColor(.orange)

                            ForEach(projectSkills) { skill in
                                SkillRow(skill: skill)
                            }
                        }

                        // System skills
                        if !systemSkills.isEmpty {
                            if !projectSkills.isEmpty {
                                Divider()
                                    .background(Color.gray.opacity(0.3))
                            }

                            Text("SYSTEM")
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundColor(.gray)

                            ForEach(systemSkills) { skill in
                                SkillRow(skill: skill)
                            }
                        }
                    }
                }
            }

            Spacer()
        }
        .padding(12)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Skill Row

private struct SkillRow: View {
    let skill: SessionState.Skill

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(skill.name)
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(.orange)

                Spacer()
            }

            if let description = skill.description {
                Text(description)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.gray)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.orange.opacity(0.05))
        )
    }
}

// MARK: - Preview

#Preview {
    let state = SessionState(
        skills: [
            .init(name: "skill-creator", type: "skill", scope: "system", origin: "custom", description: "Guide for creating effective skills"),
            .init(name: "nanobanana", type: "skill", scope: "system", origin: "custom", description: "Image generation with Gemini"),
            .init(name: "ghostty-work", type: "skill", scope: "project", origin: "custom", description: "Ghostty development workflow"),
            .init(name: "prime", type: "skill", scope: "project", origin: "custom", description: "Prime context for Terminaut"),
            .init(name: "commit", type: "command", scope: "system", origin: "custom", description: nil),  // Should be filtered out
        ]
    )

    return SkillsPane(state: state)
        .frame(width: 350, height: 400)
        .background(Color.black)
}
