import SwiftUI

/// Full-screen GSD dashboard accessible via L2 hold
/// Shows project snapshot, roadmap, and current phase detail in a 5-column layout
struct FlipScreenView: View {
    let state: SessionState

    /// Find the current phase info from the phases array
    private var currentPhaseInfo: SessionState.GSDState.PhaseInfo? {
        guard let phases = state.gsd?.phases,
              let currentPhase = state.gsd?.phase else { return nil }
        return phases.first { $0.number == currentPhase }
    }

    var body: some View {
        GeometryReader { geometry in
            let totalWidth = geometry.size.width - 80  // 40px padding each side
            let unitWidth = totalWidth / 6  // 6 units: col1=2, cols2-5=1 each

            HStack(alignment: .top, spacing: 16) {
                // Column 1: Project snapshot (double-width)
                ProjectSnapshotColumn(
                    gsd: state.gsd,
                    projectName: state.projectName
                )
                .frame(width: unitWidth * 2)

                // Column 2: Milestones
                MilestonesColumn(milestones: state.gsd?.milestones)
                    .frame(width: unitWidth)

                // Column 3: Roadmap
                RoadmapColumn(
                    phases: state.gsd?.phases,
                    currentPhase: state.gsd?.phase
                )
                .frame(width: unitWidth)

                // Column 4: Current phase detail
                PhaseDetailColumn(
                    currentPhaseInfo: currentPhaseInfo,
                    currentPlan: state.gsd?.plan
                )
                .frame(width: unitWidth)

                // Column 5: Empty (Phase 8 - Status)
                Color.clear
                    .frame(width: unitWidth)
            }
            .padding(40)
        }
        .background(Color.black.ignoresSafeArea())
    }
}

// MARK: - Preview

#Preview {
    let sampleState = SessionState(
        projectName: "terminaut-ghostty",
        gsd: .init(
            phase: 6,
            totalPhases: 8,
            phaseName: "Flip Screen Foundation",
            plan: 3,
            totalPlans: 3,
            status: "In progress",
            progress: 65,
            lastActivity: "2 minutes ago",
            coreValue: "See where you are in a project without deciphering abstract numbers",
            stage: "Execute",
            milestone: .init(name: "L2 Dashboard", description: "Full-screen GSD overview on controller trigger"),
            parseError: nil,
            phases: [
                .init(number: 1, name: "GSD Data Pipeline", status: "complete", planCount: 3, plansComplete: 3, planNames: nil),
                .init(number: 2, name: "GSD Status Header", status: "complete", planCount: 1, plansComplete: 1, planNames: nil),
                .init(number: 3, name: "Phase Hierarchy Display", status: "complete", planCount: 2, plansComplete: 2, planNames: nil),
                .init(number: 4, name: "Todos Integration", status: "complete", planCount: 1, plansComplete: 1, planNames: nil),
                .init(number: 5, name: "Summaries & Reliability", status: "complete", planCount: 1, plansComplete: 1, planNames: nil),
                .init(number: 6, name: "Flip Screen Foundation", status: "current", planCount: 3, plansComplete: 2, planNames: [
                    "Flip screen infrastructure",
                    "Project snapshot column",
                    "Roadmap and phase detail columns"
                ]),
                .init(number: 7, name: "Metrics Column", status: "pending", planCount: 2, plansComplete: 0, planNames: nil),
                .init(number: 8, name: "Status Column", status: "pending", planCount: 2, plansComplete: 0, planNames: nil),
            ],
            todos: nil,
            milestones: [
                .init(version: "v0.8", name: "MVP", status: "complete", phaseRange: "1-4", shippedAt: "2026-01-15"),
                .init(version: "v0.9", name: "L2 Dashboard", status: "current", phaseRange: "5-7", shippedAt: nil),
                .init(version: "v1.0", name: "Full Release", status: "planned", phaseRange: "8-10", shippedAt: nil),
            ]
        )
    )

    return FlipScreenView(state: sampleState)
        .frame(width: 1600, height: 1000)
}
