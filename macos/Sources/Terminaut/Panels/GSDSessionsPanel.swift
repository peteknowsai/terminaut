import SwiftUI

/// GSD Sessions Panel - displays debug/quick task status
/// Shows counts and current debug/quick info
struct GSDSessionsPanel: View {
    let state: SessionState

    private var gsd: SessionState.GSDState? {
        state.gsd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Only show if we have debug or quick sessions
            guard let gsd = gsd else {
                return AnyView(EmptyView())
            }

            // Don't show if no debug/quick activity
            guard gsd.activeDebugSessions > 0 || gsd.activeQuickTasks > 0 || gsd.isDebugMode || gsd.isQuickMode else {
                return AnyView(EmptyView())
            }

            return AnyView(
                VStack(alignment: .leading, spacing: 4) {
                    // Debug session info
                    if let debug = gsd.currentDebug {
                        DebugSessionRow(debug: debug)
                    } else if gsd.activeDebugSessions > 0 {
                        HStack(spacing: 0) {
                            Text("DEBUG SESSIONS: \(gsd.activeDebugSessions)")
                                .font(.system(size: 14, design: .monospaced))
                                .foregroundColor(.yellow)
                        }
                        .padding(.horizontal, 8)
                    }

                    // Quick task info
                    if let quick = gsd.currentQuick {
                        QuickTaskRow(quick: quick)
                    } else if gsd.activeQuickTasks > 0 {
                        HStack(spacing: 0) {
                            Text("QUICK TASKS: \(gsd.activeQuickTasks)")
                                .font(.system(size: 14, design: .monospaced))
                                .foregroundColor(.cyan)
                        }
                        .padding(.horizontal, 8)
                    }
                }
                .padding(.vertical, 4)
            )
        }
    }
}

// MARK: - Debug Session Row

private struct DebugSessionRow: View {
    let debug: SessionState.DebugSession

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Header
            HStack(spacing: 0) {
                Text("DEBUG")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(.yellow)

                Text(" ")

                Text(debug.slug)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.white)

                Text(" (\(debug.status))")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.gray)

                Spacer()
            }
            .padding(.horizontal, 8)

            // Hypothesis if present
            if let hypothesis = debug.hypothesis {
                Text("  Hypothesis: \(hypothesis)")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.8))
                    .lineLimit(2)
                    .padding(.horizontal, 8)
            }
        }
    }
}

// MARK: - Quick Task Row

private struct QuickTaskRow: View {
    let quick: SessionState.QuickTask

    var body: some View {
        HStack(spacing: 0) {
            Text("QUICK")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(.cyan)

            Text(" ")

            Text(quick.name)
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.white)
                .lineLimit(1)

            Text(" [\(quick.step)/\(quick.totalSteps)]")
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(.gray)

            Spacer()
        }
        .padding(.horizontal, 8)
    }
}

// MARK: - Preview

#Preview {
    let stateDebug = SessionState(
        gsd: .init(
            features: [],
            featuresComplete: 0,
            featuresTotal: 0,
            currentFeature: nil,
            currentDebug: .init(
                slug: "login-bug",
                status: "investigating",
                hypothesis: "Session token expires prematurely"
            ),
            currentQuick: nil,
            activeDebugSessions: 1,
            activeQuickTasks: 0,
            mode: "debug",
            parseError: nil
        )
    )

    let stateQuick = SessionState(
        gsd: .init(
            features: [],
            featuresComplete: 0,
            featuresTotal: 0,
            currentFeature: nil,
            currentDebug: nil,
            currentQuick: .init(
                name: "Update README",
                step: 2,
                totalSteps: 3
            ),
            activeDebugSessions: 0,
            activeQuickTasks: 1,
            mode: "quick",
            parseError: nil
        )
    )

    return VStack(spacing: 20) {
        GSDSessionsPanel(state: stateDebug)
            .frame(width: 320)

        GSDSessionsPanel(state: stateQuick)
            .frame(width: 320)
    }
    .background(Color.black)
}
