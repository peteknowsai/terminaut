import SwiftUI

/// Shows GSD stage and milestone at the top of the GSD section
struct GSDStatusPanel: View {
    let state: SessionState

    private var gsd: SessionState.GSDState? {
        state.gsd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Stage indicator
            if let stage = gsd?.stage {
                HStack(spacing: 8) {
                    Text("STAGE")
                        .font(.system(size: 17, design: .monospaced))
                        .foregroundColor(.gray)

                    Text(stage.uppercased())
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundColor(stageColor(stage))
                }
                .padding(.horizontal, 8)
            }

            // Milestone
            if let milestone = gsd?.milestone {
                HStack(spacing: 8) {
                    Text("Milestone")
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.gray)

                    Text(milestone.name)
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundColor(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
            }
        }
        .padding(.vertical, 4)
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
