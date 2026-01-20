import SwiftUI

/// Shows background tasks/agents currently running
struct BackgroundAgentsPanel: View {
    let state: SessionState

    private var tasks: [SessionState.BackgroundTask] {
        state.backgroundTasks ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("AGENTS")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

            if !tasks.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(tasks) { task in
                        BackgroundTaskRow(task: task)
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

struct BackgroundTaskRow: View {
    let task: SessionState.BackgroundTask

    private var statusIndicator: String {
        if task.isRunning {
            return "●"  // Running
        } else if task.isCompleted {
            return "✓"  // Completed
        }
        return "○"  // Unknown/pending
    }

    private var statusColor: Color {
        if task.isRunning {
            return .green
        } else if task.isCompleted {
            return .gray
        }
        return .yellow
    }

    var body: some View {
        HStack(spacing: 4) {
            Text(statusIndicator)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(statusColor)

            Text(task.description)
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(task.isCompleted ? .gray : .white)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer()
        }
        .padding(.horizontal, 8)
    }
}
