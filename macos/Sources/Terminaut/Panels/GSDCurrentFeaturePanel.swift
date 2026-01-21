import SwiftUI

/// GSD Current Feature Panel - displays the steps tree for the current feature
/// Shows steps with status markers: ✓ (complete), ○ (pending)
struct GSDCurrentFeaturePanel: View {
    let state: SessionState

    private var currentFeature: SessionState.CurrentFeature? {
        state.gsd?.currentFeature
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Only show if there's a current feature
            guard let feature = currentFeature else {
                return AnyView(EmptyView())
            }

            return AnyView(
                VStack(alignment: .leading, spacing: 0) {
                    // Header: Feature name with progress
                    HStack(spacing: 0) {
                        Text("◆ ")
                            .font(.system(size: 17, design: .monospaced))
                            .foregroundColor(Color(red: 0.9, green: 0.6, blue: 0.3))

                        Text(feature.name)
                            .font(.system(size: 15, weight: .medium, design: .monospaced))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        if let size = feature.size {
                            Text(" (\(size))")
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundColor(.gray.opacity(0.6))
                        }

                        Spacer()
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)

                    // Step progress: "Step 2/4"
                    HStack(spacing: 0) {
                        Text("  Step \(feature.currentStep)/\(feature.totalSteps)")
                            .font(.system(size: 14, design: .monospaced))
                            .foregroundColor(.gray)

                        Spacer()
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)

                    // Steps tree
                    StepsTreeView(steps: feature.steps, currentStep: feature.currentStep)
                }
            )
        }
    }
}

// MARK: - Steps Tree View

private struct StepsTreeView: View {
    let steps: [SessionState.StepInfo]
    let currentStep: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                StepRow(
                    step: step,
                    isLast: index == steps.count - 1,
                    isCurrent: index + 1 == currentStep
                )
            }
        }
        .padding(.leading, 16)  // Indent steps under feature
    }
}

// MARK: - Step Row

private struct StepRow: View {
    let step: SessionState.StepInfo
    let isLast: Bool
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 0) {
            // Tree connector
            Text(isLast ? "└─ " : "├─ ")
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.gray.opacity(0.5))

            // Status marker
            Text(statusMarker)
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(markerColor)

            Text(" ")

            // Step name
            Text(step.name)
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(textColor)
                .fontWeight(isCurrent ? .bold : .regular)
                .lineLimit(1)

            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 1)
    }

    private var statusMarker: String {
        if step.complete {
            return "✓"
        } else if isCurrent {
            return "●"  // Filled circle for current step
        } else {
            return "○"
        }
    }

    private var markerColor: Color {
        if step.complete {
            return Color(red: 0.4, green: 0.7, blue: 0.5)  // Muted green
        } else if isCurrent {
            return Color(red: 0.9, green: 0.6, blue: 0.3)  // Muted orange
        } else {
            return .gray
        }
    }

    private var textColor: Color {
        if step.complete {
            return .gray.opacity(0.6)
        } else if isCurrent {
            return .white
        } else {
            return .gray
        }
    }
}

// MARK: - Preview

#Preview {
    let state = SessionState(
        gsd: .init(
            features: [],
            featuresComplete: 2,
            featuresTotal: 5,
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

    return GSDCurrentFeaturePanel(state: state)
        .frame(width: 320)
        .background(Color.black)
}
