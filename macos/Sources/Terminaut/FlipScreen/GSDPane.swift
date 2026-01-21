import SwiftUI

/// GSD Pane for Flip Screen - All GSD info in one view
/// Shows: Roadmap progress, Feature list, Current feature steps, Debug/Quick status
struct GSDPane: View {
    let state: SessionState

    private var gsd: SessionState.GSDState? {
        state.gsd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            Text("GSD")
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            if let gsd = gsd {
                // Roadmap progress bar
                roadmapProgress(gsd)

                // Feature list
                featureList(gsd)

                // Current feature steps
                if let feature = gsd.currentFeature {
                    currentFeatureSteps(feature)
                }

                // Debug/Quick status
                sessionStatus(gsd)
            } else {
                Text("No GSD project")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.5))
                    .italic()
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

    // MARK: - Roadmap Progress

    @ViewBuilder
    private func roadmapProgress(_ gsd: SessionState.GSDState) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("ROADMAP")
                    .font(.system(size: 17, weight: .medium, design: .monospaced))
                    .foregroundColor(.gray)

                Spacer()

                Text("\(gsd.featuresComplete)/\(gsd.featuresTotal) features")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray)
            }

            // Progress bar
            HStack(spacing: 5) {
                Text(asciiProgressBar(percent: Double(gsd.progressPercent), width: 20))
                    .font(.system(size: 20, design: .monospaced))
                    .foregroundColor(progressColor(gsd.progressPercent))

                Text("\(gsd.progressPercent)%")
                    .font(.system(size: 20, design: .monospaced))
                    .foregroundColor(progressColor(gsd.progressPercent))
            }
        }
    }

    // MARK: - Feature List

    @ViewBuilder
    private func featureList(_ gsd: SessionState.GSDState) -> some View {
        if !gsd.features.isEmpty {
            ScrollView {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(gsd.features) { feature in
                        FeatureCard(feature: feature)
                    }
                }
            }
            .frame(maxHeight: 200)
        }
    }

    // MARK: - Current Feature Steps

    @ViewBuilder
    private func currentFeatureSteps(_ feature: SessionState.CurrentFeature) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            // Feature header
            HStack(spacing: 5) {
                Text("◆")
                    .font(.system(size: 20, design: .monospaced))
                    .foregroundColor(Color(red: 0.9, green: 0.6, blue: 0.3))

                Text(feature.name)
                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                    .foregroundColor(.white)

                Text("Step \(feature.currentStep)/\(feature.totalSteps)")
                    .font(.system(size: 16, design: .monospaced))
                    .foregroundColor(.gray)
            }

            // Steps tree
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(feature.steps.enumerated()), id: \.element.id) { index, step in
                    HStack(spacing: 5) {
                        Text(index == feature.steps.count - 1 ? "└─" : "├─")
                            .font(.system(size: 16, design: .monospaced))
                            .foregroundColor(.gray.opacity(0.5))

                        Text(step.complete ? "✓" : (index + 1 == feature.currentStep ? "●" : "○"))
                            .font(.system(size: 16, design: .monospaced))
                            .foregroundColor(stepColor(step.complete, index + 1 == feature.currentStep))

                        Text(step.name)
                            .font(.system(size: 16, design: .monospaced))
                            .foregroundColor(step.complete ? .gray.opacity(0.6) : .white)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.leading, 10)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.5), lineWidth: 1)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.05))
                )
        )
    }

    // MARK: - Session Status

    @ViewBuilder
    private func sessionStatus(_ gsd: SessionState.GSDState) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            if let debug = gsd.currentDebug {
                HStack(spacing: 5) {
                    Text("DEBUG")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.yellow)

                    Text(debug.slug)
                        .font(.system(size: 16, design: .monospaced))
                        .foregroundColor(.white)

                    Text("(\(debug.status))")
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.gray)
                }

                if let hypothesis = debug.hypothesis {
                    Text("Hypothesis: \(hypothesis)")
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.gray.opacity(0.8))
                        .lineLimit(2)
                }
            }

            if let quick = gsd.currentQuick {
                HStack(spacing: 5) {
                    Text("QUICK")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.cyan)

                    Text(quick.name)
                        .font(.system(size: 16, design: .monospaced))
                        .foregroundColor(.white)

                    Text("[\(quick.step)/\(quick.totalSteps)]")
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.gray)
                }
            }

            // Session counts if no active session
            if gsd.currentDebug == nil && gsd.currentQuick == nil {
                HStack(spacing: 16) {
                    Text("DEBUG: \(gsd.activeDebugSessions)")
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.gray)

                    Text("QUICK: \(gsd.activeQuickTasks)")
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.gray)
                }
            }
        }
    }

    // MARK: - Helpers

    private func progressColor(_ percent: Int) -> Color {
        if percent >= 80 { return .green }
        if percent >= 50 { return .orange }
        return Color(red: 0.4, green: 0.7, blue: 0.5)
    }

    private func stepColor(_ complete: Bool, _ isCurrent: Bool) -> Color {
        if complete { return Color(red: 0.4, green: 0.7, blue: 0.5) }
        if isCurrent { return Color(red: 0.9, green: 0.6, blue: 0.3) }
        return .gray
    }
}

// MARK: - Feature Card

private struct FeatureCard: View {
    let feature: SessionState.FeatureInfo

    var body: some View {
        HStack(spacing: 8) {
            Text(feature.statusMarker)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(markerColor)

            Text(feature.name)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(textColor)
                .lineLimit(1)

            if let size = feature.size {
                Text("(\(size))")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.5))
            }

            Spacer()
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(feature.isInProgress ? Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.1) : Color.clear)
        )
    }

    private var markerColor: Color {
        if feature.isComplete { return Color(red: 0.4, green: 0.7, blue: 0.5) }
        if feature.isInProgress { return Color(red: 0.9, green: 0.6, blue: 0.3) }
        return .gray
    }

    private var textColor: Color {
        if feature.isComplete { return .gray.opacity(0.6) }
        return .white
    }
}

// MARK: - Preview

#Preview {
    let state = SessionState(
        gsd: .init(
            features: [
                .init(name: "User Auth", status: "complete", size: "medium"),
                .init(name: "Dashboard", status: "complete", size: "small"),
                .init(name: "Activity Feed", status: "in_progress", size: "medium"),
                .init(name: "Notifications", status: "pending", size: "large"),
            ],
            featuresComplete: 2,
            featuresTotal: 4,
            currentFeature: .init(
                name: "Activity Feed",
                size: "medium",
                steps: [
                    .init(name: "Create component", complete: true),
                    .init(name: "Add API endpoint", complete: true),
                    .init(name: "Wire up to store", complete: false),
                    .init(name: "Add tests", complete: false),
                ],
                currentStep: 3,
                totalSteps: 4
            ),
            currentDebug: nil,
            currentQuick: nil,
            activeDebugSessions: 0,
            activeQuickTasks: 0,
            mode: "feature",
            parseError: nil
        )
    )

    return GSDPane(state: state)
        .frame(width: 400, height: 600)
        .background(Color.black)
}
