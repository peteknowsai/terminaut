import SwiftUI

/// Shows GSD todos from .planning/todos/pending/
struct TodosPanel: View {
    let state: SessionState

    private var todos: [SessionState.TodoItem] {
        state.gsd?.todos ?? []
    }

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

            if !todos.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(todos) { todo in
                        Text("- \(todo.content)")
                            .font(.system(size: 17, design: .monospaced))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .padding(.horizontal, 8)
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
