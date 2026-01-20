import SwiftUI

/// Full-screen GSD dashboard accessible via L2 hold
/// Shows project snapshot, roadmap, and current phase detail in a 5-column layout
struct FlipScreenView: View {
    let state: SessionState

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

                // Column 2: Roadmap
                PlaceholderColumn(title: "ROADMAP")
                    .frame(width: unitWidth)

                // Column 3: Current phase detail
                PlaceholderColumn(title: "PHASE")
                    .frame(width: unitWidth)

                // Column 4: Empty (Phase 7 - Metrics)
                Color.clear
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

// MARK: - Placeholder Column

/// Temporary placeholder for column content during Phase 6
private struct PlaceholderColumn: View {
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            Text("(coming in 06-02/06-03)")
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(.gray.opacity(0.5))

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

// MARK: - Preview

#Preview {
    FlipScreenView(state: SessionState())
        .frame(width: 1600, height: 1000)
}
