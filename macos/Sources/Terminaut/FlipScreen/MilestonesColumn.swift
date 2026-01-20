import SwiftUI

/// Milestones column for flip screen - displays project milestones with status indicators
/// Per CONTEXT.md: cards with status indicators, current milestone highlighted
struct MilestonesColumn: View {
    let milestones: [SessionState.GSDState.MilestoneInfo]?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            Text("MILESTONES")
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            // Milestone cards
            if let milestones = milestones, !milestones.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(milestones) { milestone in
                            MilestoneCard(milestone: milestone)
                        }
                    }
                }
            } else {
                Text("No milestones defined")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.5))
                    .italic()
            }

            Spacer()
        }
        .padding(12)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Milestone Card

private struct MilestoneCard: View {
    let milestone: SessionState.GSDState.MilestoneInfo

    var body: some View {
        HStack(spacing: 8) {
            // Status indicator
            Text(statusIndicator)
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(indicatorColor)

            // Version + name stack
            VStack(alignment: .leading, spacing: 2) {
                Text(milestone.version)
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(.white)

                Text(milestone.name)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.gray)
                    .lineLimit(1)
            }

            Spacer()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(borderColor, lineWidth: milestone.isCurrent ? 2 : 1)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(backgroundColor)
                )
        )
    }

    private var statusIndicator: String {
        if milestone.isComplete {
            return "\u{2713}"  // Checkmark
        } else if milestone.isCurrent {
            return "\u{25C6}"  // Diamond
        } else {
            return "\u{25CB}"  // Circle
        }
    }

    private var indicatorColor: Color {
        if milestone.isComplete {
            return Color(red: 0.4, green: 0.7, blue: 0.5)  // Muted green
        } else if milestone.isCurrent {
            return Color(red: 0.9, green: 0.6, blue: 0.3)  // Muted orange
        } else {
            return .gray
        }
    }

    private var borderColor: Color {
        if milestone.isCurrent {
            return Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.8)  // Orange border
        } else {
            return Color.gray.opacity(0.3)
        }
    }

    private var backgroundColor: Color {
        if milestone.isCurrent {
            return Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.1)  // Subtle orange bg
        } else {
            return Color.clear
        }
    }
}

// MARK: - Preview

#Preview {
    MilestonesColumn(
        milestones: [
            .init(version: "v0.8", name: "MVP", status: "complete", phaseRange: "1-4", shippedAt: "2026-01-15"),
            .init(version: "v0.9", name: "L2 Dashboard", status: "current", phaseRange: "5-7", shippedAt: nil),
            .init(version: "v1.0", name: "Full Release", status: "planned", phaseRange: "8-10", shippedAt: nil),
        ]
    )
    .frame(width: 200, height: 400)
    .background(Color.black)
}
