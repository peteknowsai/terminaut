import SwiftUI

/// Shows pull requests for the repository (open + recently closed)
struct GitPanel: View {
    let state: SessionState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider()
                .background(Color.gray.opacity(0.3))
                .padding(.horizontal, 8)
                .padding(.vertical, 8)

            Text("PRs")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

            if let prs = state.openPRs, !prs.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(prs) { pr in
                        PRRow(pr: pr)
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

struct PRRow: View {
    let pr: SessionState.PullRequest

    var body: some View {
        HStack(spacing: 0) {
            // PR number
            Text(String(format: "#%-4d ", pr.number))
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(pr.isClosed ? .gray : .green)

            // Title
            Text(pr.title)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(pr.isClosed ? .gray : .white)
                .strikethrough(pr.isClosed, color: .gray)
                .lineLimit(2)

            Spacer()

            // Status text
            Text(statusText)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(statusColor)
        }
        .padding(.horizontal, 8)
    }

    private var statusText: String {
        if pr.isClosed {
            return pr.state == "MERGED" ? "MERGED" : "CLOSED"
        } else if pr.isDraft == true {
            return "DRAFT"
        }
        return "OPEN"
    }

    private var statusColor: Color {
        if pr.isClosed {
            return pr.state == "MERGED" ? .purple : .gray
        } else if pr.isDraft == true {
            return .gray
        }
        return .green
    }
}
