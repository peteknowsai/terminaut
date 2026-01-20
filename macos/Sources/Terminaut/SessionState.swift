import Foundation
import Combine

/// Represents the state of a Claude Code session
/// This is populated from terminaut-daemon via WebSocket
struct SessionState: Codable {
    var projectName: String?
    var model: String?
    var version: String?
    var cwd: String?
    var contextPercent: Double?
    var quotaPercent: Double?
    var quotaResetsAt: String?
    var gitBranch: String?
    var gitUncommitted: Int?
    var gitAhead: Int?
    var gitBehind: Int?
    var gitLastCommit: String?
    var currentTool: String?
    var todos: [TodoItem]?
    var openPRs: [PullRequest]?
    var backgroundTasks: [BackgroundTask]?
    var skills: [Skill]?
    var usedCommands: [String]?
    var timestamp: Date?
    var context: ContextBreakdown?
    var gsd: GSDState?

    struct GSDState: Codable {
        // Existing fields
        var phase: Int?
        var totalPhases: Int?
        var phaseName: String?
        var plan: Int?
        var totalPlans: Int?
        var status: String?  // "Ready to plan" | "Planning" | "Ready to execute" | "In progress" | "Phase complete"
        var progress: Int?   // 0-100
        var lastActivity: String?  // Formatted as relative time by daemon (e.g., "5 minutes ago")
        var coreValue: String?

        // NEW fields (matching TypeScript GSDState from daemon/src/types.ts)
        var stage: String?           // "Map" | "Init" | "Discuss" | "Plan" | "Execute" | "Verify" | "Unknown"
        var milestone: Milestone?    // From PROJECT.md "What This Is" section
        var parseError: String?      // Surface parsing failures to UI
        var phases: [PhaseInfo]?     // List of all phases from ROADMAP.md
        var todos: [TodoItem]?       // GSD todos from .planning/todos/pending/
        var milestones: [MilestoneInfo]?  // List of all milestones from ROADMAP.md

        // Nested types
        struct Milestone: Codable {
            let name: String
            let description: String
        }

        struct PhaseInfo: Codable, Identifiable {
            var id: Int { number }
            let number: Int
            let name: String
            let status: String  // "pending" | "current" | "complete"
            let planCount: Int?
            let plansComplete: Int?
            let planNames: [String]?

            var isPending: Bool { status == "pending" }
            var isCurrent: Bool { status == "current" }
            var isComplete: Bool { status == "complete" }
        }

        struct MilestoneInfo: Codable, Identifiable {
            var id: String { version }
            let version: String       // "v1.0"
            let name: String          // "MVP"
            let status: String        // "complete" | "current" | "planned"
            let phaseRange: String    // "1-4"
            let shippedAt: String?    // "2026-01-15"

            var isComplete: Bool { status == "complete" }
            var isCurrent: Bool { status == "current" }
            var isPlanned: Bool { status == "planned" }
        }

        /// Display string like "Phase 1/4: Setup"
        var phaseDisplay: String? {
            guard let p = phase, let t = totalPhases else { return nil }
            if let name = phaseName {
                return "Phase \(p)/\(t): \(name)"
            }
            return "Phase \(p)/\(t)"
        }

        /// Display string like "Plan 2/5"
        var planDisplay: String? {
            guard let p = plan, let t = totalPlans else { return nil }
            return "Plan \(p)/\(t)"
        }

        /// Simplified status for display in header
        var statusEmoji: String {
            guard let s = status?.lowercased() else { return "📋" }
            if s.contains("plan") { return "📝" }
            if s.contains("execute") || s.contains("progress") { return "⚡" }
            if s.contains("complete") { return "✓" }
            return "📋"
        }

        /// NEW computed property for stage display with emoji
        var stageDisplay: String {
            guard let s = stage else { return "Unknown" }
            switch s {
            case "Map": return "Map"
            case "Init": return "Init"
            case "Discuss": return "Discuss"
            case "Plan": return "Plan"
            case "Execute": return "Execute"
            case "Verify": return "Verify"
            default: return s
            }
        }

        /// Convenience: Check if parsing had errors
        var hasParseError: Bool {
            parseError != nil && !parseError!.isEmpty
        }

        /// The GSD command to advance to the next stage
        var upNextCommand: String? {
            guard let stage = stage else { return nil }
            let n = phase ?? 1

            switch stage {
            case "Map": return "/new-project"
            case "Init": return "/discuss-phase \(n)"
            case "Discuss": return "/plan-phase \(n)"
            case "Plan": return "/execute-phase \(n)"
            case "Execute": return "/verify-work"
            case "Verify": return nil  // Phase complete, no next command
            default: return nil
            }
        }
    }

    struct TodoItem: Codable, Identifiable {
        var id: String { content }
        let content: String
        let status: String
        let activeForm: String?
    }

    struct PullRequest: Codable, Identifiable {
        var id: Int { number }
        let number: Int
        let title: String
        let author: String?
        let isDraft: Bool?
        let updatedAt: String?
        let state: String?
        let closedAt: String?

        var isClosed: Bool {
            guard let s = state?.uppercased() else { return false }
            return s == "CLOSED" || s == "MERGED"
        }
    }

    struct BackgroundTask: Codable, Identifiable {
        var id: String { sessionId }
        let sessionId: String
        let description: String
        let webUrl: String
        let status: String?
        let startedAt: String?

        var isRunning: Bool {
            status?.lowercased() == "running"
        }

        var isCompleted: Bool {
            status?.lowercased() == "completed"
        }
    }

    struct Skill: Codable, Identifiable {
        var id: String { "\(scope)-\(type)-\(name)" }
        let name: String
        let type: String
        let scope: String
        let description: String?

        var isCommand: Bool { type == "command" }
        var isSkill: Bool { type == "skill" }
        var isAgent: Bool { type == "agent" }
        var isProject: Bool { scope == "project" }
        var isSystem: Bool { scope == "system" }
    }

    struct ContextBreakdown: Codable {
        var totalInputTokens: Int?
        var totalOutputTokens: Int?
        var maxTokens: Int?
        var usedPercent: Int?
        var remainingPercent: Int?
        var currentInput: Int?
        var currentOutput: Int?
        var cacheCreation: Int?
        var cacheRead: Int?

        var totalTokens: Int? {
            guard let input = totalInputTokens, let output = totalOutputTokens else { return nil }
            return input + output
        }

        func percent(of value: Int?) -> Double {
            guard let value = value, let max = maxTokens, max > 0 else { return 0 }
            return Double(value) / Double(max) * 100
        }
    }

    static let empty = SessionState()
}

// MARK: - WebSocket Message Types

private struct WebSocketMessage: Codable {
    let type: String  // "full", "diff", "connected", "pong"
    let project: String
    let data: SessionState?
    let diff: SessionState?
    let timestamp: String?
}

// MARK: - SessionStateWatcher

/// Watches session state via WebSocket connection to terminaut-daemon
class SessionStateWatcher: ObservableObject {
    @Published var state: SessionState = .empty
    @Published var isConnected: Bool = false

    private let daemonURL = URL(string: "ws://localhost:19876")!
    private var webSocketTask: URLSessionWebSocketTask?
    private var projectPath: String = ""
    private var projectName: String = ""
    private var reconnectTimer: Timer?
    private var pingTimer: Timer?
    private let backgroundQueue = DispatchQueue(label: "com.terminaut.websocket", qos: .utility)

    // Fallback: file-based watcher for when daemon isn't running
    private let statesDir: URL
    private var fileMonitor: DispatchSourceFileSystemObject?
    private var fileDescriptor: Int32 = -1
    private var pollTimer: Timer?

    init() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        statesDir = home.appendingPathComponent(".terminaut/states")
        print("[StateWatcher] INIT - WebSocket mode with file fallback")
    }

    deinit {
        stopWatching()
    }

    /// Set the project path to watch for
    func watchProject(path: String) {
        log("watchProject: \(path)")
        projectPath = path

        // Compute project name (same logic as terminaut-sync.sh)
        projectName = URL(fileURLWithPath: path).lastPathComponent
            .filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }

        // Try WebSocket first, fall back to file watching
        connectWebSocket()
    }

    func startWatching() {
        // Create directory if needed
        try? FileManager.default.createDirectory(at: statesDir, withIntermediateDirectories: true)
        log("startWatching")
    }

    func stopWatching() {
        log("stopWatching")

        // Stop WebSocket
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        reconnectTimer?.invalidate()
        reconnectTimer = nil
        pingTimer?.invalidate()
        pingTimer = nil

        // Stop file fallback
        pollTimer?.invalidate()
        pollTimer = nil
        fileMonitor?.cancel()
        fileMonitor = nil
        if fileDescriptor >= 0 {
            close(fileDescriptor)
            fileDescriptor = -1
        }
    }

    // MARK: - WebSocket Connection

    private func connectWebSocket() {
        log("Connecting to daemon WebSocket...")

        let session = URLSession(configuration: .default)
        webSocketTask = session.webSocketTask(with: daemonURL)
        webSocketTask?.resume()

        receiveMessage()
        startPingTimer()

        // Request state for our project after connection
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.requestProjectState()
        }
    }

    private func receiveMessage() {
        webSocketTask?.receive { [weak self] result in
            switch result {
            case .success(let message):
                self?.handleMessage(message)
                self?.receiveMessage()  // Continue listening

            case .failure(let error):
                self?.log("WebSocket error: \(error)")
                self?.handleDisconnect()
            }
        }
    }

    private func handleMessage(_ message: URLSessionWebSocketTask.Message) {
        backgroundQueue.async { [weak self] in
            guard let self = self else { return }

            switch message {
            case .string(let text):
                self.parseMessage(text)
            case .data(let data):
                if let text = String(data: data, encoding: .utf8) {
                    self.parseMessage(text)
                }
            @unknown default:
                break
            }
        }
    }

    private func parseMessage(_ text: String) {
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let message = try decoder.decode(WebSocketMessage.self, from: text.data(using: .utf8)!)

            switch message.type {
            case "connected":
                log("Connected to daemon")
                DispatchQueue.main.async {
                    self.isConnected = true
                    self.stopFileFallback()
                }

            case "full":
                if message.project == projectName, let data = message.data {
                    log("Received full state for \(message.project)")
                    DispatchQueue.main.async {
                        self.state = data
                    }
                }

            case "diff":
                if message.project == projectName, let diff = message.diff {
                    log("Received diff for \(message.project)")
                    DispatchQueue.main.async {
                        self.applyDiff(diff)
                    }
                }

            case "pong":
                // Heartbeat response, connection is alive
                break

            default:
                log("Unknown message type: \(message.type)")
            }
        } catch {
            log("Parse error: \(error)")
        }
    }

    private func applyDiff(_ diff: SessionState) {
        // Apply non-nil fields from diff to current state
        if let v = diff.projectName { state.projectName = v }
        if let v = diff.model { state.model = v }
        if let v = diff.version { state.version = v }
        if let v = diff.cwd { state.cwd = v }
        if let v = diff.contextPercent { state.contextPercent = v }
        if let v = diff.quotaPercent { state.quotaPercent = v }
        if let v = diff.quotaResetsAt { state.quotaResetsAt = v }
        if let v = diff.gitBranch { state.gitBranch = v }
        if let v = diff.gitUncommitted { state.gitUncommitted = v }
        if let v = diff.gitAhead { state.gitAhead = v }
        if let v = diff.gitBehind { state.gitBehind = v }
        if let v = diff.gitLastCommit { state.gitLastCommit = v }
        if let v = diff.todos { state.todos = v }
        if let v = diff.openPRs { state.openPRs = v }
        if let v = diff.backgroundTasks { state.backgroundTasks = v }
        if let v = diff.skills { state.skills = v }
        if let v = diff.usedCommands { state.usedCommands = v }
        if let v = diff.context { state.context = v }
        if let v = diff.gsd { state.gsd = v }
        if let v = diff.timestamp { state.timestamp = v }
    }

    private func requestProjectState() {
        guard !projectName.isEmpty else { return }

        let request = ["type": "requestState", "project": projectName]
        if let data = try? JSONSerialization.data(withJSONObject: request),
           let text = String(data: data, encoding: .utf8) {
            webSocketTask?.send(.string(text)) { [weak self] error in
                if let error = error {
                    self?.log("Failed to request state: \(error)")
                }
            }
        }
    }

    private func startPingTimer() {
        pingTimer?.invalidate()
        pingTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.sendPing()
        }
    }

    private func sendPing() {
        let ping = ["type": "ping"]
        if let data = try? JSONSerialization.data(withJSONObject: ping),
           let text = String(data: data, encoding: .utf8) {
            webSocketTask?.send(.string(text)) { _ in }
        }
    }

    private func handleDisconnect() {
        DispatchQueue.main.async {
            self.isConnected = false
        }

        // Start file fallback
        startFileFallback()

        // Schedule reconnection
        reconnectTimer?.invalidate()
        reconnectTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
            self?.connectWebSocket()
        }
    }

    // MARK: - File Fallback (when daemon isn't running)

    private func startFileFallback() {
        guard projectName.isEmpty == false else { return }
        log("Starting file fallback for \(projectName)")

        let stateFile = statesDir.appendingPathComponent("project-\(projectName).json")

        // Read immediately
        readStateFromFile(stateFile)

        // Poll every 1 second (slower than WebSocket but still responsive)
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.readStateFromFile(stateFile)
        }
    }

    private func stopFileFallback() {
        pollTimer?.invalidate()
        pollTimer = nil
        fileMonitor?.cancel()
        fileMonitor = nil
        if fileDescriptor >= 0 {
            close(fileDescriptor)
            fileDescriptor = -1
        }
    }

    private func readStateFromFile(_ url: URL) {
        backgroundQueue.async { [weak self] in
            do {
                let data = try Data(contentsOf: url)
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                let newState = try decoder.decode(SessionState.self, from: data)

                DispatchQueue.main.async {
                    self?.state = newState
                }
            } catch {
                // File might not exist yet, that's OK
            }
        }
    }

    // MARK: - Logging

    private func log(_ msg: String) {
        print("[StateWatcher] \(msg)")
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".terminaut/watcher.log")
        let line = "\(Date()): \(msg)\n"
        if let data = line.data(using: .utf8) {
            if let handle = try? FileHandle(forWritingTo: url) {
                handle.seekToEndOfFile()
                handle.write(data)
                handle.closeFile()
            } else {
                try? data.write(to: url)
            }
        }
    }
}
