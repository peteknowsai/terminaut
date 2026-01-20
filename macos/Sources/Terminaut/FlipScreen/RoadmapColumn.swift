import SwiftUI

/// Roadmap column for flip screen - displays ALL phases as expanded cards
/// Per CONTEXT.md: expanded cards, checkmark for completed, subtle highlight for current
struct RoadmapColumn: View {
    let phases: [SessionState.GSDState.PhaseInfo]?
    let currentPhase: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            Text("ROADMAP")
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            // Phase cards
            if let phases = phases, !phases.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(phases) { phase in
                            PhaseCard(
                                phase: phase,
                                isCurrent: phase.number == currentPhase
                            )
                        }
                    }
                }
            } else {
                Text("No phases defined")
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

// MARK: - Phase Card

private struct PhaseCard: View {
    let phase: SessionState.GSDState.PhaseInfo
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 8) {
            // Status indicator
            Text(statusIndicator)
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(indicatorColor)

            // Phase number + name
            Text("\(phase.number). \(phase.name)")
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.white)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(borderColor, lineWidth: isCurrent ? 2 : 1)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(backgroundColor)
                )
        )
    }

    private var statusIndicator: String {
        if phase.isComplete {
            return "\u{2713}"  // Checkmark
        } else if phase.isCurrent {
            return "\u{25C6}"  // Diamond
        } else {
            return "\u{25CB}"  // Circle
        }
    }

    private var indicatorColor: Color {
        if phase.isComplete {
            return Color(red: 0.4, green: 0.7, blue: 0.5)  // Muted green
        } else if phase.isCurrent {
            return Color(red: 0.9, green: 0.6, blue: 0.3)  // Muted orange
        } else {
            return .gray
        }
    }

    // Current phase gets subtle highlight via brighter border
    private var borderColor: Color {
        if isCurrent {
            return Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.8)  // Orange border
        } else {
            return Color.gray.opacity(0.3)
        }
    }

    private var backgroundColor: Color {
        if isCurrent {
            return Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.1)  // Subtle orange bg
        } else {
            return Color.clear
        }
    }
}

// MARK: - Preview

#Preview {
    RoadmapColumn(
        phases: [
            .init(number: 1, name: "GSD Data Pipeline", status: "complete", planCount: 3, plansComplete: 3, planNames: nil),
            .init(number: 2, name: "GSD Status Header", status: "complete", planCount: 1, plansComplete: 1, planNames: nil),
            .init(number: 3, name: "Phase Hierarchy Display", status: "complete", planCount: 2, plansComplete: 2, planNames: nil),
            .init(number: 4, name: "Todos Integration", status: "complete", planCount: 1, plansComplete: 1, planNames: nil),
            .init(number: 5, name: "Summaries & Reliability", status: "complete", planCount: 1, plansComplete: 1, planNames: nil),
            .init(number: 6, name: "Flip Screen Foundation", status: "current", planCount: 3, plansComplete: 1, planNames: ["Infrastructure", "Project Column", "Roadmap & Phase"]),
            .init(number: 7, name: "Metrics Column", status: "pending", planCount: 2, plansComplete: 0, planNames: nil),
            .init(number: 8, name: "Status Column", status: "pending", planCount: 2, plansComplete: 0, planNames: nil),
        ],
        currentPhase: 6
    )
    .frame(width: 280, height: 500)
    .background(Color.black)
}
