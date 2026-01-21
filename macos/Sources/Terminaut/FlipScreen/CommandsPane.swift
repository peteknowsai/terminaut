import SwiftUI

/// Commands Pane for Flip Screen - All extensibility (commands, skills, agents, tools)
/// Organized by: Custom (project then system) vs Built-in (system only)
struct CommandsPane: View {
    let state: SessionState

    // MARK: - Filtered Data

    private var allItems: [SessionState.Skill] {
        state.skills ?? []
    }

    // Custom items (user-added)
    private var customProjectCommands: [SessionState.Skill] {
        allItems.filter { $0.isCommand && $0.isProject && $0.isCustom }
    }
    private var customProjectSkills: [SessionState.Skill] {
        allItems.filter { $0.isSkill && $0.isProject && $0.isCustom }
    }
    private var customProjectAgents: [SessionState.Skill] {
        allItems.filter { $0.isAgent && $0.isProject && $0.isCustom }
    }
    private var customProjectTools: [SessionState.Skill] {
        allItems.filter { $0.isTool && $0.isProject && $0.isCustom }
    }

    private var customSystemCommands: [SessionState.Skill] {
        allItems.filter { $0.isCommand && $0.isSystem && $0.isCustom }
    }
    private var customSystemSkills: [SessionState.Skill] {
        allItems.filter { $0.isSkill && $0.isSystem && $0.isCustom }
    }
    private var customSystemAgents: [SessionState.Skill] {
        allItems.filter { $0.isAgent && $0.isSystem && $0.isCustom }
    }
    private var customSystemTools: [SessionState.Skill] {
        allItems.filter { $0.isTool && $0.isSystem && $0.isCustom }
    }

    // Built-in items (come with Claude Code)
    private var builtinAgents: [SessionState.Skill] {
        allItems.filter { $0.isAgent && $0.isBuiltin }
    }
    private var builtinTools: [SessionState.Skill] {
        allItems.filter { $0.isTool && $0.isBuiltin }
    }

    private var hasCustomProjectItems: Bool {
        !customProjectCommands.isEmpty || !customProjectSkills.isEmpty ||
        !customProjectAgents.isEmpty || !customProjectTools.isEmpty
    }

    private var hasCustomSystemItems: Bool {
        !customSystemCommands.isEmpty || !customSystemSkills.isEmpty ||
        !customSystemAgents.isEmpty || !customSystemTools.isEmpty
    }

    private var hasBuiltinItems: Bool {
        !builtinAgents.isEmpty || !builtinTools.isEmpty
    }

    private var hasCustomItems: Bool {
        hasCustomProjectItems || hasCustomSystemItems
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            Text("EXTENSIONS")
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            if allItems.isEmpty {
                Text("No extensions available")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.5))
                    .italic()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // CUSTOM section (user-added)
                        if hasCustomItems {
                            customSection
                        }

                        // BUILT-IN section
                        if hasBuiltinItems {
                            if hasCustomItems {
                                Divider()
                                    .background(Color.gray.opacity(0.3))
                            }
                            builtinSection
                        }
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

    // MARK: - Custom Section (user-added items)

    private var customSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("CUSTOM")
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(.cyan)

            // Project items first
            if hasCustomProjectItems {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Project")
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundColor(.blue)

                    if !customProjectCommands.isEmpty {
                        ItemGroup(title: "Commands", items: customProjectCommands, color: .green, prefix: "/")
                    }
                    if !customProjectSkills.isEmpty {
                        ItemGroup(title: "Skills", items: customProjectSkills, color: .orange, prefix: "/")
                    }
                    if !customProjectAgents.isEmpty {
                        ItemGroup(title: "Agents", items: customProjectAgents, color: .purple, prefix: nil)
                    }
                    if !customProjectTools.isEmpty {
                        ItemGroup(title: "Tools", items: customProjectTools, color: .yellow, prefix: nil)
                    }
                }
            }

            // System items
            if hasCustomSystemItems {
                VStack(alignment: .leading, spacing: 10) {
                    Text("System")
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundColor(.gray)

                    if !customSystemCommands.isEmpty {
                        ItemGroup(title: "Commands", items: customSystemCommands, color: .green.opacity(0.8), prefix: "/")
                    }
                    if !customSystemSkills.isEmpty {
                        ItemGroup(title: "Skills", items: customSystemSkills, color: .orange.opacity(0.8), prefix: "/")
                    }
                    if !customSystemAgents.isEmpty {
                        ItemGroup(title: "Agents", items: customSystemAgents, color: .purple.opacity(0.8), prefix: nil)
                    }
                    if !customSystemTools.isEmpty {
                        ItemGroup(title: "Tools", items: customSystemTools, color: .yellow.opacity(0.8), prefix: nil)
                    }
                }
            }
        }
    }

    // MARK: - Built-in Section

    private var builtinSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("BUILT-IN")
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(.gray.opacity(0.7))

            if !builtinAgents.isEmpty {
                ItemGroup(title: "Agents", items: builtinAgents, color: .purple.opacity(0.5), prefix: nil, dimmed: true)
            }
            if !builtinTools.isEmpty {
                ItemGroup(title: "Tools", items: builtinTools, color: .yellow.opacity(0.5), prefix: nil, dimmed: true)
            }
        }
    }
}

// MARK: - Item Group

private struct ItemGroup: View {
    let title: String
    let items: [SessionState.Skill]
    let color: Color
    let prefix: String?
    var dimmed: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            // Group header
            HStack(spacing: 5) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                Text(title)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundColor(color)
                Text("(\(items.count))")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.gray)
            }

            // Items
            ForEach(items) { item in
                ItemRow(item: item, color: color, prefix: prefix, dimmed: dimmed)
            }
        }
    }
}

// MARK: - Item Row

private struct ItemRow: View {
    let item: SessionState.Skill
    let color: Color
    let prefix: String?
    var dimmed: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 0) {
                if let prefix = prefix {
                    Text(prefix)
                        .font(.system(size: 16, weight: .medium, design: .monospaced))
                        .foregroundColor(color.opacity(dimmed ? 0.4 : 0.6))
                }
                Text(item.name)
                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                    .foregroundColor(color.opacity(dimmed ? 0.6 : 1.0))
            }

            if let description = item.description, !description.isEmpty {
                Text(description)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.gray.opacity(dimmed ? 0.4 : 0.7))
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(color.opacity(dimmed ? 0.02 : 0.05))
        )
    }
}

// MARK: - Preview

#Preview {
    let state = SessionState(
        skills: [
            // Custom Project
            .init(name: "prime", type: "command", scope: "project", origin: "custom", description: "Load project context"),
            .init(name: "deploy", type: "command", scope: "project", origin: "custom", description: "Deploy to production"),
            .init(name: "ghostty-work", type: "skill", scope: "project", origin: "custom", description: "Ghostty development workflow"),
            // Custom System
            .init(name: "git_status", type: "command", scope: "system", origin: "custom", description: "Show git status"),
            .init(name: "question", type: "command", scope: "system", origin: "custom", description: "Answer questions"),
            .init(name: "skill-creator", type: "skill", scope: "system", origin: "custom", description: "Create new skills"),
            .init(name: "nanobanana", type: "skill", scope: "system", origin: "custom", description: "Image generation"),
            .init(name: "test-coverage", type: "agent", scope: "system", origin: "custom", description: "Analyze test coverage"),
            // Built-in
            .init(name: "Explore", type: "agent", scope: "system", origin: "builtin", description: "Fast codebase exploration"),
            .init(name: "Plan", type: "agent", scope: "system", origin: "builtin", description: "Implementation planning"),
            .init(name: "Read", type: "tool", scope: "system", origin: "builtin", description: "Read files"),
            .init(name: "Write", type: "tool", scope: "system", origin: "builtin", description: "Write files"),
            .init(name: "Edit", type: "tool", scope: "system", origin: "builtin", description: "Edit files"),
            .init(name: "Bash", type: "tool", scope: "system", origin: "builtin", description: "Run shell commands"),
        ]
    )

    return CommandsPane(state: state)
        .frame(width: 400, height: 600)
        .background(Color.black)
}
