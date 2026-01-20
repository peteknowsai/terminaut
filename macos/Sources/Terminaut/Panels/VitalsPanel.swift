import SwiftUI

/// Shows context usage and weekly quota as visual gauges
struct VitalsPanel: View {
    let state: SessionState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            vitalGauge(
                label: "CTX",
                value: state.contextPercent ?? 0,
                color: contextColor
            )

            vitalGauge(
                label: "WEEK",
                value: state.quotaPercent ?? 0,
                color: quotaColor
            )

            // Session stats row
            HStack(spacing: 16) {
                if let toolCalls = state.toolCallCount, toolCalls > 0 {
                    statBadge(icon: "wrench.fill", value: "\(toolCalls)", label: "tools")
                }
                if let commits = state.commitsThisWeek, commits > 0 {
                    statBadge(icon: "arrow.triangle.branch", value: "\(commits)", label: "commits")
                }
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }

    private func statBadge(icon: String, value: String, label: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundColor(.gray)
            Text(value)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.gray)
        }
    }

    private func vitalGauge(label: String, value: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray)

                Spacer()

                Text(String(format: "%.0f%%", value))
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(color)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background bar
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 12)

                    // Value bar
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: geometry.size.width * CGFloat(value / 100.0), height: 12)
                }
            }
            .frame(height: 12)
        }
    }

    private var contextColor: Color {
        guard let value = state.contextPercent else { return .gray }
        if value >= 80 { return .red }
        if value >= 60 { return .orange }
        return .cyan
    }

    private var quotaColor: Color {
        guard let value = state.quotaPercent else { return .gray }
        if value >= 80 { return .red }
        if value >= 60 { return .orange }
        return .green
    }
}
