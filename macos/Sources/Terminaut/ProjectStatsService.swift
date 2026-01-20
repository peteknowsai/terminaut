import Foundation
import Combine

/// Statistics for a project aggregated from session state files
struct ProjectStats {
    let projectPath: String
    var commitsThisWeek: Int?
    var toolCallCount: Int?
    var lastUpdated: Date?

    /// Check if we have any meaningful stats to display
    var hasStats: Bool {
        (commitsThisWeek ?? 0) > 0 || (toolCallCount ?? 0) > 0
    }

    /// Formatted commits text
    var commitsText: String? {
        guard let commits = commitsThisWeek, commits > 0 else { return nil }
        return "\(commits) commit\(commits == 1 ? "" : "s")"
    }

    /// Formatted tool calls text
    var toolCallsText: String? {
        guard let tools = toolCallCount, tools > 0 else { return nil }
        return "\(tools) tool\(tools == 1 ? "" : "s")"
    }

    /// Combined stats text for display
    var displayText: String? {
        let parts = [commitsText, toolCallsText].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " | ")
    }
}

/// Service that aggregates project statistics from daemon state files
class ProjectStatsService: ObservableObject {
    static let shared = ProjectStatsService()

    @Published private(set) var stats: [String: ProjectStats] = [:]
    @Published private(set) var isLoading: Bool = false

    private let statesDir: URL
    private var refreshTimer: Timer?

    private init() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        statesDir = home.appendingPathComponent(".terminaut/states")
    }

    /// Get stats for a specific project path
    func stats(for projectPath: String) -> ProjectStats? {
        // Normalize path for lookup
        let normalizedPath = (projectPath as NSString).expandingTildeInPath
        return stats[normalizedPath]
    }

    /// Refresh stats from all state files
    func refresh() {
        guard !isLoading else { return }
        isLoading = true

        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }

            let newStats = self.loadAllStats()

            DispatchQueue.main.async {
                self.stats = newStats
                self.isLoading = false
            }
        }
    }

    /// Start periodic refresh (call when launcher appears)
    func startRefreshing(interval: TimeInterval = 10) {
        refresh()

        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    /// Stop periodic refresh (call when launcher disappears)
    func stopRefreshing() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    // MARK: - Private

    private func loadAllStats() -> [String: ProjectStats] {
        var result: [String: ProjectStats] = [:]

        guard FileManager.default.fileExists(atPath: statesDir.path) else {
            return result
        }

        do {
            let files = try FileManager.default.contentsOfDirectory(
                at: statesDir,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            )

            for file in files {
                guard file.pathExtension == "json",
                      file.lastPathComponent.hasPrefix("project-") else { continue }

                if let stats = parseStateFile(file) {
                    result[stats.projectPath] = stats
                }
            }
        } catch {
            print("[ProjectStatsService] Error reading states dir: \(error)")
        }

        return result
    }

    private func parseStateFile(_ url: URL) -> ProjectStats? {
        do {
            let data = try Data(contentsOf: url)
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]

            guard let cwd = json?["cwd"] as? String else { return nil }

            // Expand ~ in path
            let normalizedPath = (cwd as NSString).expandingTildeInPath

            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            let lastUpdated = attrs[.modificationDate] as? Date

            return ProjectStats(
                projectPath: normalizedPath,
                commitsThisWeek: json?["commitsThisWeek"] as? Int,
                toolCallCount: json?["toolCallCount"] as? Int,
                lastUpdated: lastUpdated
            )
        } catch {
            // File might not be valid JSON, that's OK
            return nil
        }
    }
}
