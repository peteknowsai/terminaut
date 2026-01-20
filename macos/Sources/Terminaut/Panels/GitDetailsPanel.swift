import SwiftUI

/// Shows expanded git status with branch, uncommitted changes, and ahead/behind
struct GitDetailsPanel: View {
    let state: SessionState

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("GIT")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.horizontal, 8)
                .padding(.bottom, 2)

            // Branch
            gitRow(label: "branch", value: state.gitBranch ?? "---", color: .cyan)

            // Uncommitted changes
            gitRow(
                label: "uncommitted",
                value: "\(state.gitUncommitted ?? 0)",
                color: (state.gitUncommitted ?? 0) > 0 ? .yellow : .gray
            )

            // Ahead
            let ahead = state.gitAhead ?? 0
            gitRow(
                label: "ahead",
                value: ahead > 0 ? "+\(ahead)" : "0",
                color: ahead > 0 ? .green : .gray
            )

            // Behind
            let behind = state.gitBehind ?? 0
            gitRow(
                label: "behind",
                value: behind > 0 ? "-\(behind)" : "0",
                color: behind > 0 ? .red : .gray
            )
        }
        .padding(.vertical, 4)
    }

    private func gitRow(label: String, value: String, color: Color) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.gray)
                .frame(width: 100, alignment: .leading)

            Text(value)
                .font(.system(size: 14, weight: .medium, design: .monospaced))
                .foregroundColor(color)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer()
        }
        .padding(.horizontal, 8)
    }
}
