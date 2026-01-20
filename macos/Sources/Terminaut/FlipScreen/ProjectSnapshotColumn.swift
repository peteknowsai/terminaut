import SwiftUI

struct ProjectSnapshotColumn: View {
    let gsd: SessionState.GSDState?
    let projectName: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Project name with label
            Text("Project: \(projectName ?? "Unknown")")
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .foregroundColor(.white)

            // Core value (full text)
            if let coreValue = gsd?.coreValue {
                Text(coreValue)
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundColor(.gray)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Position + Progress
            if let gsd = gsd {
                positionSection(gsd)
            }

            // Milestone
            if let milestone = gsd?.milestone {
                milestoneSection(milestone, phaseNum: gsd?.phase ?? 1)
            }

            // Stage indicator
            if let stage = gsd?.stage {
                stageIndicator(stage)
            }

            Spacer()
        }
        .padding(16)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func positionSection(_ gsd: SessionState.GSDState) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            // Phase X of Y
            if let phase = gsd.phase, let total = gsd.totalPhases {
                Text("Phase \(phase) of \(total)")
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundColor(.white)
            }

            // Progress bar
            if let progress = gsd.progress {
                HStack(spacing: 4) {
                    Text(asciiProgressBar(percent: Double(progress), width: 20))
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(progressColor(progress))
                    Text("\(progress)%")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(progressColor(progress))
                }
            }
        }
    }

    @ViewBuilder
    private func milestoneSection(_ milestone: SessionState.GSDState.Milestone, phaseNum: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Milestone \(phaseNum): \(milestone.name)")
                .font(.system(size: 15, weight: .medium, design: .monospaced))
                .foregroundColor(.white)
            Text(milestone.description)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(.gray)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func stageIndicator(_ stage: String) -> some View {
        Text(stage.uppercased())
            .font(.system(size: 17, weight: .bold, design: .monospaced))
            .foregroundColor(stageColor(stage))
            .padding(.top, 8)
    }

    // Color helpers (matching GSDStatusBanner colors)
    private func progressColor(_ progress: Int) -> Color {
        if progress >= 80 { return .green }
        if progress >= 50 { return .orange }
        return Color(red: 0.4, green: 0.7, blue: 0.5)  // Muted green
    }

    private func stageColor(_ stage: String) -> Color {
        switch stage {
        case "Map": return Color(red: 0.6, green: 0.4, blue: 0.8)      // Muted purple
        case "Init": return Color(red: 0.4, green: 0.5, blue: 0.8)    // Muted blue
        case "Discuss": return Color(red: 0.4, green: 0.7, blue: 0.8) // Muted cyan
        case "Plan": return Color(red: 0.4, green: 0.7, blue: 0.5)    // Muted green
        case "Execute": return Color(red: 0.9, green: 0.6, blue: 0.3) // Muted orange
        case "Verify": return Color(red: 0.5, green: 0.8, blue: 0.7)  // Muted mint
        default: return .gray
        }
    }
}

// MARK: - Preview

#Preview {
    let sampleGSD = SessionState.GSDState(
        phase: 6,
        totalPhases: 8,
        phaseName: "Flip Screen Foundation",
        plan: 2,
        totalPlans: 3,
        status: "In progress",
        progress: 60,
        lastActivity: "5 minutes ago",
        coreValue: "See where you are in a project without deciphering abstract numbers",
        stage: "Execute",
        milestone: .init(name: "L2 Dashboard", description: "Full-screen GSD overview on controller trigger"),
        parseError: nil,
        phases: nil,
        todos: nil
    )

    return ProjectSnapshotColumn(gsd: sampleGSD, projectName: "terminaut-ghostty")
        .frame(width: 400, height: 500)
        .background(Color.black)
}
