import SwiftUI

/// Shows project name and path at the top of the control panel
struct ProjectHeaderPanel: View {
    let state: SessionState

    private var projectName: String {
        state.projectName ?? state.cwd?.split(separator: "/").last.map(String.init) ?? "Unknown"
    }

    private var shortenedPath: String {
        guard let path = state.cwd else { return "---" }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(projectName)
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .foregroundColor(.white)

            Text(shortenedPath)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(.gray)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }
}
