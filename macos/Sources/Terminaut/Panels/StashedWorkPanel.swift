import SwiftUI

/// Panel showing stashed work with swap button
/// ┌─ STASHED ──────────────────────┐
/// │ ● main +3 files (2m ago)  [↔]  │
/// └────────────────────────────────┘
struct StashedWorkPanel: View {
    let projectPath: String
    let onRestore: () -> Void

    @State private var stashInfo: StashInfo?
    @State private var isLoading = false
    @State private var errorMessage: String?

    // Refresh timer
    @State private var refreshTimer: Timer?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider()
                .background(Color.gray.opacity(0.3))
                .padding(.horizontal, 8)
                .padding(.vertical, 8)

            Text("STASHED")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

            if isLoading {
                HStack(spacing: 0) {
                    Text(" swapping...")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(.yellow)
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 4)
            } else if let info = stashInfo {
                StashedWorkRow(info: info, onRestore: handleRestore)
                    .padding(.bottom, 4)
            } else {
                Text(" (none)")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
            }

            // Show error if any
            if let error = errorMessage {
                Text(" ! \(error)")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.red)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
            }
        }
        .onAppear {
            refreshStashInfo()
            startRefreshTimer()
        }
        .onDisappear {
            stopRefreshTimer()
        }
        .onChange(of: projectPath) { _ in
            refreshStashInfo()
        }
    }

    private func startRefreshTimer() {
        // Refresh every 2 seconds to catch external changes
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            refreshStashInfo()
        }
    }

    private func stopRefreshTimer() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    private func refreshStashInfo() {
        stashInfo = GitManager.shared.getStashInfo(in: projectPath)
    }

    private func handleRestore() {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                try await GitManager.shared.restoreStashedWork(in: projectPath)
                await MainActor.run {
                    isLoading = false
                    refreshStashInfo()
                    onRestore()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = error.localizedDescription
                    // Clear error after 5 seconds
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                        self.errorMessage = nil
                    }
                }
            }
        }
    }
}

struct StashedWorkRow: View {
    let info: StashInfo
    let onRestore: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            // Stash indicator
            Text(StatusChar.pending)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.yellow)

            Text(" ")
                .font(.system(size: 17, design: .monospaced))

            // Branch name
            Text(info.branch)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.white)

            // File count
            Text(" +\(info.fileCount) files")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)

            // Time ago
            Text(" (\(info.timeAgo))")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)

            Spacer()

            // Swap button
            Button { onRestore() } label: {
                Text("[swap]")
                    .font(.system(size: 17, design: .monospaced))
            }
            .buttonStyle(.plain)
            .foregroundColor(.yellow)
            .help("Swap current work with stashed work")
        }
        .padding(.horizontal, 8)
    }
}

// MARK: - Preview

#Preview {
    VStack {
        StashedWorkPanel(
            projectPath: "/Users/pete/Projects/terminaut-ghostty",
            onRestore: { print("Restore!") }
        )

        // With stash info
        StashedWorkRow(
            info: StashInfo(
                branch: "main",
                fileCount: 3,
                timestamp: Date().addingTimeInterval(-120)
            ),
            onRestore: { print("Restore!") }
        )
        .padding()
    }
    .background(Color.black)
    .frame(width: 400)
}
