import SwiftUI

/// GSD Roadmap Panel - displays progress bar + feature list
/// Shows features with status markers: ✓ (complete), ◆ (in_progress), ○ (pending)
struct GSDRoadmapPanel: View {
    let state: SessionState

    private var gsd: SessionState.GSDState? {
        state.gsd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with progress bar
            HStack(spacing: 0) {
                Text("ROADMAP")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray)

                Spacer()

                if let gsd = gsd, gsd.featuresTotal > 0 {
                    Text("\(gsd.featuresComplete)/\(gsd.featuresTotal)")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)

            // Progress bar
            if let gsd = gsd, gsd.featuresTotal > 0 {
                HStack(spacing: 0) {
                    Text(asciiProgressBar(percent: Double(gsd.progressPercent), width: 18))
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(progressColor)
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 6)
            }

            // Feature list
            if let features = gsd?.features, !features.isEmpty {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(features) { feature in
                        FeatureRow(feature: feature)
                    }
                }
            } else {
                Text(" No features defined")
                    .font(.system(size: 17, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.6))
                    .italic()
                    .padding(.horizontal, 8)
            }
        }
        .padding(.bottom, 4)
    }

    private var progressColor: Color {
        guard let gsd = gsd else { return .gray }
        let percent = gsd.progressPercent
        if percent >= 80 { return .green }
        if percent >= 50 { return .orange }
        return Color(red: 0.4, green: 0.7, blue: 0.5)  // Muted green
    }
}

// MARK: - Feature Row

private struct FeatureRow: View {
    let feature: SessionState.FeatureInfo

    var body: some View {
        HStack(spacing: 0) {
            // Status marker
            Text(feature.statusMarker)
                .font(.system(size: 17, design: .monospaced))
                .foregroundColor(markerColor)

            Text(" ")

            // Feature name
            Text(feature.name)
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(textColor)
                .lineLimit(1)

            // Size indicator
            if let size = feature.size {
                Text(" (\(size))")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.6))
            }

            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 1)
        .background(
            feature.isInProgress
                ? Color(red: 0.9, green: 0.6, blue: 0.3).opacity(0.1)
                : Color.clear
        )
    }

    private var markerColor: Color {
        if feature.isComplete {
            return Color(red: 0.4, green: 0.7, blue: 0.5)  // Muted green
        } else if feature.isInProgress {
            return Color(red: 0.9, green: 0.6, blue: 0.3)  // Muted orange
        } else {
            return .gray
        }
    }

    private var textColor: Color {
        if feature.isComplete {
            return .gray.opacity(0.6)
        } else {
            return .white
        }
    }
}

// MARK: - Preview

#Preview {
    let state = SessionState(
        gsd: .init(
            features: [
                .init(name: "User Authentication", status: "complete", size: "medium"),
                .init(name: "Dashboard Layout", status: "complete", size: "small"),
                .init(name: "Activity Feed", status: "in_progress", size: "medium"),
                .init(name: "Notifications", status: "pending", size: "large"),
                .init(name: "Settings Page", status: "pending", size: "small"),
            ],
            featuresComplete: 2,
            featuresTotal: 5,
            currentFeature: nil,
            currentDebug: nil,
            currentQuick: nil,
            activeDebugSessions: 0,
            activeQuickTasks: 0,
            mode: "feature",
            parseError: nil
        )
    )

    return GSDRoadmapPanel(state: state)
        .frame(width: 320)
        .background(Color.black)
}
