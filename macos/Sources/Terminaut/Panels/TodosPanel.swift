import SwiftUI

/// Shows the current todo list from Claude Code
struct TodosPanel: View {
    let state: SessionState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider()
                .background(Color.gray.opacity(0.3))
                .padding(.horizontal, 8)
                .padding(.vertical, 8)

            Text("TODOS")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

            if let todos = state.todos, !todos.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(todos) { todo in
                        todoRow(todo)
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

    private func todoRow(_ todo: SessionState.TodoItem) -> some View {
        HStack(alignment: .top, spacing: 0) {
            // Status indicator (text-based)
            Text(statusChar(for: todo.status))
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(statusColor(for: todo.status))

            Text(" ")
                .font(.system(size: 17, design: .monospaced))

            // Task content
            if todo.status == "in_progress", let activeForm = todo.activeForm {
                Text(activeForm)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.cyan)
                    .lineLimit(2)
            } else {
                Text(todo.content)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(todo.status == "completed" ? .gray : .white)
                    .strikethrough(todo.status == "completed", color: .gray)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(.horizontal, 8)
    }

    private func statusChar(for status: String) -> String {
        switch status {
        case "completed": return StatusChar.completed
        case "in_progress": return StatusChar.inProgress
        default: return StatusChar.pending
        }
    }

    private func statusColor(for status: String) -> Color {
        switch status {
        case "completed": return .green
        case "in_progress": return .cyan
        default: return .gray
        }
    }
}
