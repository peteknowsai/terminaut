import SwiftUI

/// Shows current git branch with uncommitted/ahead/behind status
/// BRANCH main +3 ↑1 ↓0
struct BranchPanel: View {
    let state: SessionState

    var body: some View {
        HStack(spacing: 0) {
            Text("GIT  ")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)

            // Branch name
            if let branch = state.gitBranch, !branch.isEmpty {
                Text(branch)
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(branchColor)
                    .lineLimit(1)

                // Uncommitted changes
                if let uncommitted = state.gitUncommitted, uncommitted > 0 {
                    Text(" +\(uncommitted)")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(.yellow)
                }

                // Ahead/behind
                if let ahead = state.gitAhead, ahead > 0 {
                    Text(" ↑\(ahead)")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(.green)
                }

                if let behind = state.gitBehind, behind > 0 {
                    Text(" ↓\(behind)")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(.red)
                }
            } else {
                Text("(no repo)")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray)
            }

            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
    }

    private var branchColor: Color {
        guard let branch = state.gitBranch else { return .gray }
        // Highlight main/master branches
        if branch == "main" || branch == "master" {
            return .cyan
        }
        // WIP branch gets yellow
        if branch.hasPrefix("_terminaut") {
            return .yellow
        }
        return .white
    }
}

// MARK: - Preview

#Preview {
    VStack(alignment: .leading, spacing: 8) {
        // Normal state
        BranchPanel(state: SessionState(
            gitBranch: "main",
            gitUncommitted: 3,
            gitAhead: 1,
            gitBehind: 0
        ))

        // Feature branch, behind
        BranchPanel(state: SessionState(
            gitBranch: "feature/auto-stash",
            gitUncommitted: 0,
            gitAhead: 2,
            gitBehind: 1
        ))

        // WIP branch
        BranchPanel(state: SessionState(
            gitBranch: "_terminaut_wip",
            gitUncommitted: 5,
            gitAhead: 0,
            gitBehind: 0
        ))

        // No repo
        BranchPanel(state: SessionState())
    }
    .background(Color.black)
    .frame(width: 400)
}
