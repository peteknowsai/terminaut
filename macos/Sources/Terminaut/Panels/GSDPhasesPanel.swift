import SwiftUI

/// GSD Phases Panel - displays all project phases with status indicators
/// Shows: checkmarks (complete), diamonds (current), circles (pending)
/// Current phase auto-expands to show plan names
struct GSDPhasesPanel: View {
    let state: SessionState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider()
                .background(Color.gray.opacity(0.3))
                .padding(.horizontal, 8)
                .padding(.vertical, 8)

            Text("PHASES")
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

            // Guard: No GSD project
            guard let gsd = state.gsd else {
                return AnyView(
                    Text(" No GSD project")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(.gray.opacity(0.6))
                        .italic()
                        .padding(.horizontal, 8)
                        .padding(.bottom, 4)
                )
            }

            // Guard: No phases defined
            guard let phases = gsd.phases, !phases.isEmpty else {
                return AnyView(
                    Text(" No phases defined")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(.gray.opacity(0.6))
                        .padding(.horizontal, 8)
                        .padding(.bottom, 4)
                )
            }

            return AnyView(
                VStack(alignment: .leading, spacing: 0) {
                    PhaseListView(
                        phases: phases,
                        currentPhase: gsd.phase,
                        currentPlan: gsd.plan
                    )

                    ProgressBarRow(progress: gsd.progress ?? 0)
                        .padding(.top, 8)
                }
                .padding(.bottom, 4)
            )
        }
    }
}

// MARK: - Phase List View

struct PhaseListView: View {
    let phases: [SessionState.GSDState.PhaseInfo]
    let currentPhase: Int?
    let currentPlan: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(phases) { phase in
                VStack(alignment: .leading, spacing: 0) {
                    PhaseRow(phase: phase)

                    // Expand current phase to show plans
                    if phase.isCurrent, let planNames = phase.planNames, !planNames.isEmpty {
                        PlanListView(
                            planNames: planNames,
                            currentPlanIndex: currentPlan != nil ? currentPlan! - 1 : nil
                        )
                    }
                }
            }
        }
    }
}

// MARK: - Phase Row

struct PhaseRow: View {
    let phase: SessionState.GSDState.PhaseInfo

    // Status indicator characters
    private var statusIndicator: String {
        if phase.isComplete {
            return "\u{2713}"  // Checkmark
        } else if phase.isCurrent {
            return "\u{25C6}"  // Diamond
        } else {
            return "\u{25CB}"  // Circle
        }
    }

    // Colors for status indicators
    private var indicatorColor: Color {
        if phase.isComplete {
            return Color(red: 0.4, green: 0.7, blue: 0.5)  // Muted green
        } else if phase.isCurrent {
            return Color(red: 0.9, green: 0.6, blue: 0.3)  // Muted orange
        } else {
            return .gray
        }
    }

    private var textColor: Color {
        if phase.isComplete {
            return .gray.opacity(0.6)
        } else {
            return .white
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Text(statusIndicator)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(indicatorColor)

            Text(" \(phase.number). \(phase.name)")
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(textColor)
                .lineLimit(1)

            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 1)
        .background(
            phase.isCurrent
                ? Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.1)
                : Color.clear
        )
    }
}

// MARK: - Plan List View

struct PlanListView: View {
    let planNames: [String]
    let currentPlanIndex: Int?  // 0-based index

    private let maxVisible = 5

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            let visiblePlans = Array(planNames.prefix(maxVisible))
            let overflow = planNames.count - maxVisible

            ForEach(Array(visiblePlans.enumerated()), id: \.offset) { index, name in
                PlanRow(
                    name: name,
                    isCurrent: index == currentPlanIndex
                )
            }

            if overflow > 0 {
                Text("    + \(overflow) more")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.6))
                    .padding(.horizontal, 8)
            }
        }
        .padding(.leading, 16)  // Indent plans under phase
    }
}

struct PlanRow: View {
    let name: String
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 0) {
            Text("> ")
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.gray)

            Text(name)
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(isCurrent ? .white : .gray)
                .fontWeight(isCurrent ? .bold : .regular)
                .lineLimit(1)

            Spacer()
        }
        .padding(.horizontal, 8)
    }
}

// MARK: - Progress Bar Row

struct ProgressBarRow: View {
    let progress: Int

    private var progressColor: Color {
        if progress >= 80 {
            return .red
        } else if progress >= 60 {
            return .orange
        } else {
            return .green
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Text(asciiProgressBar(percent: Double(progress), width: 14))
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(progressColor)

            Text(String(format: " %3d%%", progress))
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(progressColor)

            Spacer()
        }
        .padding(.horizontal, 8)
    }
}

// MARK: - Preview

#Preview {
    let state = SessionState(
        gsd: .init(
            phase: 3,
            totalPhases: 8,
            phaseName: "Phase Hierarchy Display",
            plan: 2,
            totalPlans: 4,
            status: "In progress",
            progress: 25,
            lastActivity: "5 minutes ago",
            coreValue: "See where you are in a project",
            stage: "Execute",
            milestone: nil,
            parseError: nil,
            phases: [
                .init(number: 1, name: "GSD Data Pipeline", status: "complete", planCount: 3, plansComplete: 3, planNames: nil),
                .init(number: 2, name: "GSD Status Header", status: "complete", planCount: 1, plansComplete: 1, planNames: nil),
                .init(number: 3, name: "Phase Hierarchy Display", status: "current", planCount: 4, plansComplete: 1, planNames: [
                    "Daemon phase parsing",
                    "GSD phases panel UI",
                    "Expand/collapse interaction",
                    "Visual polish"
                ]),
                .init(number: 4, name: "Plan Details View", status: "pending", planCount: 3, plansComplete: 0, planNames: nil),
                .init(number: 5, name: "Skills Panel", status: "pending", planCount: 2, plansComplete: 0, planNames: nil),
                .init(number: 6, name: "Context Breakdown", status: "pending", planCount: 2, plansComplete: 0, planNames: nil),
                .init(number: 7, name: "Voice Integration", status: "pending", planCount: 3, plansComplete: 0, planNames: nil),
                .init(number: 8, name: "Controller Integration", status: "pending", planCount: 3, plansComplete: 0, planNames: nil),
            ]
        )
    )

    return GSDPhasesPanel(state: state)
        .frame(width: 320)
        .background(Color.black)
}
