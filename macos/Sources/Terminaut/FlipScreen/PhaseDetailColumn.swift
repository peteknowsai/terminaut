import SwiftUI

/// Phase detail column for flip screen - shows current phase's plans with status
/// Displays: phase name as header, all plans with status indicators
struct PhaseDetailColumn: View {
    let currentPhaseInfo: SessionState.GSDState.PhaseInfo?
    let currentPlan: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header: Current phase name or "CURRENT PHASE"
            Text(headerText)
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)
                .lineLimit(1)

            // Plans list
            if let phase = currentPhaseInfo, let planNames = phase.planNames, !planNames.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(planNames.enumerated()), id: \.offset) { index, name in
                            FlipScreenPlanRow(
                                name: name,
                                index: index,
                                isComplete: isComplete(index: index),
                                isCurrent: index == (currentPlan ?? 1) - 1
                            )
                        }
                    }
                }
            } else if currentPhaseInfo != nil {
                Text("No plans defined")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.5))
                    .italic()
            } else {
                Text("No current phase")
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

    private var headerText: String {
        if let phase = currentPhaseInfo {
            return "PHASE \(phase.number): \(phase.name.uppercased())"
        }
        return "CURRENT PHASE"
    }

    private func isComplete(index: Int) -> Bool {
        guard let plansComplete = currentPhaseInfo?.plansComplete else { return false }
        return index < plansComplete
    }
}

// MARK: - Flip Screen Plan Row

private struct FlipScreenPlanRow: View {
    let name: String
    let index: Int
    let isComplete: Bool
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 8) {
            // Status indicator
            Text(statusIndicator)
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(indicatorColor)

            // Plan name
            Text(name)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(textColor)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            isCurrent
                ? Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.1)
                : Color.clear
        )
        .cornerRadius(2)
    }

    private var statusIndicator: String {
        if isComplete {
            return "\u{2713}"  // Checkmark
        } else if isCurrent {
            return "\u{25C6}"  // Diamond
        } else {
            return "\u{25CB}"  // Circle
        }
    }

    private var indicatorColor: Color {
        if isComplete {
            return Color(red: 0.4, green: 0.7, blue: 0.5)  // Muted green
        } else if isCurrent {
            return Color(red: 0.9, green: 0.6, blue: 0.3)  // Muted orange
        } else {
            return .gray
        }
    }

    private var textColor: Color {
        if isComplete {
            return .gray.opacity(0.7)
        } else if isCurrent {
            return .white
        } else {
            return .gray
        }
    }
}

// MARK: - Preview

#Preview {
    let samplePhase = SessionState.GSDState.PhaseInfo(
        number: 6,
        name: "Flip Screen Foundation",
        status: "current",
        planCount: 3,
        plansComplete: 1,
        planNames: [
            "Flip screen infrastructure",
            "Project snapshot column",
            "Roadmap and phase detail columns"
        ]
    )

    return PhaseDetailColumn(
        currentPhaseInfo: samplePhase,
        currentPlan: 2
    )
    .frame(width: 280, height: 300)
    .background(Color.black)
}
