import SwiftUI

/// Banner displayed when daemon WebSocket connection is lost
struct ConnectionBanner: View {
    let isConnected: Bool

    var body: some View {
        if !isConnected {
            Text("Daemon disconnected")
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(Color.orange.opacity(0.8))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(Color.red.opacity(0.15))
        }
    }
}

#Preview("Disconnected") {
    VStack {
        ConnectionBanner(isConnected: false)
        Spacer()
    }
    .frame(width: 280, height: 100)
    .background(Color.black)
}

#Preview("Connected") {
    VStack {
        ConnectionBanner(isConnected: true)
        Text("Banner hidden when connected")
            .foregroundColor(.gray)
        Spacer()
    }
    .frame(width: 280, height: 100)
    .background(Color.black)
}
