import Foundation

/// Information about stashed work
struct StashInfo {
    let branch: String           // Original branch (e.g., "main")
    let fileCount: Int           // Number of files changed
    let timestamp: Date          // When stashed

    var timeAgo: String {
        let interval = Date().timeIntervalSince(timestamp)
        if interval < 60 { return "now" }
        if interval < 3600 { return "\(Int(interval / 60))m ago" }
        if interval < 86400 { return "\(Int(interval / 3600))h ago" }
        return "\(Int(interval / 86400))d ago"
    }
}

/// Manages git stash operations for seamless context switching
class GitManager {
    static let shared = GitManager()
    private let wipBranch = "_terminaut_wip"

    private init() {}

    // MARK: - Public API

    /// Check if there's stashed work on WIP branch for this project
    func hasStashedWork(in projectPath: String) -> Bool {
        // Check if WIP branch exists
        let result = runGit(["branch", "--list", wipBranch], in: projectPath)
        return !result.output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Get info about stashed work (for UI display)
    func getStashInfo(in projectPath: String) -> StashInfo? {
        guard hasStashedWork(in: projectPath) else { return nil }

        // Get the original branch from the WIP commit message
        let logResult = runGit(["log", wipBranch, "-1", "--format=%s"], in: projectPath)
        let commitMsg = logResult.output.trimmingCharacters(in: .whitespacesAndNewlines)

        // Parse branch from commit message "WIP from <branch>"
        var originalBranch = "unknown"
        if commitMsg.hasPrefix("WIP from ") {
            originalBranch = String(commitMsg.dropFirst("WIP from ".count))
        }

        // Get file count from WIP commit
        let diffResult = runGit(["diff", "--stat", "\(wipBranch)^", wipBranch], in: projectPath)
        let fileCount = diffResult.output.components(separatedBy: "\n")
            .filter { $0.contains("|") }
            .count

        // Get commit timestamp
        let timeResult = runGit(["log", wipBranch, "-1", "--format=%ci"], in: projectPath)
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        let timestamp = dateFormatter.date(from: timeResult.output.trimmingCharacters(in: .whitespacesAndNewlines)) ?? Date()

        return StashInfo(
            branch: originalBranch,
            fileCount: fileCount,
            timestamp: timestamp
        )
    }

    /// Check if there are uncommitted changes in the working directory
    func hasUncommittedChanges(in projectPath: String) -> Bool {
        let result = runGit(["status", "--porcelain"], in: projectPath)
        return !result.output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Get current branch name
    func getCurrentBranch(in projectPath: String) -> String? {
        let result = runGit(["rev-parse", "--abbrev-ref", "HEAD"], in: projectPath)
        guard result.exitCode == 0 else { return nil }
        let branch = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        return branch.isEmpty ? nil : branch
    }

    /// Stash current work: commit uncommitted changes to WIP branch
    /// Returns true if stash was created, false if nothing to stash
    func stashWork(in projectPath: String) async throws -> Bool {
        // Check if git repo
        guard isGitRepo(projectPath) else {
            print("[GitManager] Not a git repo: \(projectPath)")
            return false
        }

        // Check for uncommitted changes
        guard hasUncommittedChanges(in: projectPath) else {
            print("[GitManager] No uncommitted changes to stash")
            return false
        }

        // Get current branch
        guard let currentBranch = getCurrentBranch(in: projectPath) else {
            throw GitError.noBranch
        }

        // Don't stash if already on WIP branch
        guard currentBranch != wipBranch else {
            print("[GitManager] Already on WIP branch, skipping stash")
            return false
        }

        print("[GitManager] Stashing work from \(currentBranch)...")

        // Step 1: Git stash everything (including untracked)
        let stashResult = runGit(["stash", "push", "-u", "-m", "terminaut_temp_stash"], in: projectPath)
        guard stashResult.exitCode == 0 else {
            throw GitError.stashFailed(stashResult.error)
        }

        // Step 2: Create/checkout WIP branch from current position
        let checkoutResult = runGit(["checkout", "-B", wipBranch], in: projectPath)
        guard checkoutResult.exitCode == 0 else {
            // Try to restore stash if checkout failed
            _ = runGit(["stash", "pop"], in: projectPath)
            throw GitError.checkoutFailed(checkoutResult.error)
        }

        // Step 3: Pop the stash onto WIP branch
        let popResult = runGit(["stash", "pop"], in: projectPath)
        guard popResult.exitCode == 0 else {
            // Checkout failed state, try to recover
            _ = runGit(["checkout", currentBranch], in: projectPath)
            throw GitError.stashPopFailed(popResult.error)
        }

        // Step 4: Add all and commit
        _ = runGit(["add", "-A"], in: projectPath)
        let commitResult = runGit(["commit", "-m", "WIP from \(currentBranch)"], in: projectPath)
        guard commitResult.exitCode == 0 else {
            throw GitError.commitFailed(commitResult.error)
        }

        // Step 5: Switch back to original branch
        let returnResult = runGit(["checkout", currentBranch], in: projectPath)
        guard returnResult.exitCode == 0 else {
            throw GitError.checkoutFailed(returnResult.error)
        }

        print("[GitManager] Successfully stashed work to \(wipBranch)")
        return true
    }

    /// Restore stashed work: swap current state with WIP branch
    func restoreStashedWork(in projectPath: String) async throws {
        // Check if git repo
        guard isGitRepo(projectPath) else {
            throw GitError.notAGitRepo
        }

        // Check if WIP branch exists
        guard hasStashedWork(in: projectPath) else {
            throw GitError.noStash
        }

        // Get current branch
        guard let currentBranch = getCurrentBranch(in: projectPath), currentBranch != wipBranch else {
            throw GitError.noBranch
        }

        print("[GitManager] Restoring stashed work, swapping with current...")

        let hasCurrentChanges = hasUncommittedChanges(in: projectPath)

        // Step 1: If we have uncommitted changes, stash them first
        if hasCurrentChanges {
            let stashResult = runGit(["stash", "push", "-u", "-m", "terminaut_swap_temp"], in: projectPath)
            guard stashResult.exitCode == 0 else {
                throw GitError.stashFailed(stashResult.error)
            }
        }

        // Step 2: Get the changes from WIP branch using cherry-pick or show
        // First, get the WIP commit's changes
        let showResult = runGit(["stash", "-u"], in: projectPath)

        // Alternative approach: checkout WIP files directly
        // Get list of changed files in WIP commit
        let diffNamesResult = runGit(["diff", "--name-only", "\(wipBranch)^", wipBranch], in: projectPath)
        let wipFiles = diffNamesResult.output.components(separatedBy: "\n").filter { !$0.isEmpty }

        // Checkout those files from WIP branch
        if !wipFiles.isEmpty {
            for file in wipFiles {
                _ = runGit(["checkout", wipBranch, "--", file], in: projectPath)
            }
        }

        // Step 3: Now update WIP branch with our previously stashed changes (if any)
        if hasCurrentChanges {
            // Switch to WIP branch
            _ = runGit(["checkout", wipBranch], in: projectPath)

            // Reset to clean state (parent of WIP commit)
            _ = runGit(["reset", "--hard", "HEAD^"], in: projectPath)

            // Pop our temp stash
            let popResult = runGit(["stash", "pop"], in: projectPath)
            guard popResult.exitCode == 0 else {
                // Try to recover
                _ = runGit(["checkout", currentBranch], in: projectPath)
                throw GitError.stashPopFailed(popResult.error)
            }

            // Commit the swapped changes
            _ = runGit(["add", "-A"], in: projectPath)
            _ = runGit(["commit", "-m", "WIP from \(currentBranch)"], in: projectPath)

            // Switch back to original branch
            _ = runGit(["checkout", currentBranch], in: projectPath)
        } else {
            // No current changes to swap, just delete the WIP branch
            _ = runGit(["branch", "-D", wipBranch], in: projectPath)
        }

        print("[GitManager] Successfully restored stashed work")
    }

    /// Clear stashed work without restoring (delete WIP branch)
    func clearStash(in projectPath: String) throws {
        guard hasStashedWork(in: projectPath) else { return }

        let result = runGit(["branch", "-D", wipBranch], in: projectPath)
        guard result.exitCode == 0 else {
            throw GitError.deleteBranchFailed(result.error)
        }

        print("[GitManager] Cleared stash (deleted \(wipBranch))")
    }

    // MARK: - Private Helpers

    private func isGitRepo(_ path: String) -> Bool {
        let result = runGit(["rev-parse", "--git-dir"], in: path)
        return result.exitCode == 0
    }

    private struct GitResult {
        let output: String
        let error: String
        let exitCode: Int32
    }

    private func runGit(_ args: [String], in directory: String) -> GitResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = args
        process.currentDirectoryURL = URL(fileURLWithPath: directory)

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        do {
            try process.run()
            process.waitUntilExit()

            let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()

            return GitResult(
                output: String(data: outputData, encoding: .utf8) ?? "",
                error: String(data: errorData, encoding: .utf8) ?? "",
                exitCode: process.terminationStatus
            )
        } catch {
            return GitResult(output: "", error: error.localizedDescription, exitCode: -1)
        }
    }
}

// MARK: - Errors

enum GitError: LocalizedError {
    case notAGitRepo
    case noBranch
    case noStash
    case stashFailed(String)
    case stashPopFailed(String)
    case checkoutFailed(String)
    case commitFailed(String)
    case deleteBranchFailed(String)
    case mergeConflict

    var errorDescription: String? {
        switch self {
        case .notAGitRepo:
            return "Not a git repository"
        case .noBranch:
            return "Could not determine current branch"
        case .noStash:
            return "No stashed work found"
        case .stashFailed(let msg):
            return "Failed to stash: \(msg)"
        case .stashPopFailed(let msg):
            return "Failed to restore stash: \(msg)"
        case .checkoutFailed(let msg):
            return "Failed to checkout: \(msg)"
        case .commitFailed(let msg):
            return "Failed to commit: \(msg)"
        case .deleteBranchFailed(let msg):
            return "Failed to delete branch: \(msg)"
        case .mergeConflict:
            return "Merge conflict occurred"
        }
    }
}
