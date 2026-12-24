import SwiftUI

/// Shown instead of the app during maintenance, or when this version is too old to keep working.
struct ServiceScreen: View {
    let block: RemoteConfig.Block
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            Image("Sprout").resizable().scaledToFit().frame(height: 200).accessibilityHidden(true)
            Text(title)
                .font(.system(.title, design: .rounded).weight(.heavy))
                .multilineTextAlignment(.center)
                .padding(.top, 20)
            Text(message)
                .font(.body)
                .foregroundStyle(Color.ink.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.top, 8)
            if case .maintenance(_, let eta?, _) = block, eta > Date() {
                Text("Back by \(eta.formatted(date: .omitted, time: .shortened))")
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Color.mint, in: Capsule())
                    .padding(.top, 16)
            }
            Spacer()
            if case .update(_, let url?) = block {
                Button("Update Bunny Plate") { openURL(url) }.buttonStyle(.primary)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvas.ignoresSafeArea())
    }

    private var title: String {
        switch block {
        case .maintenance(_, _, let urgent): urgent ? "We’ll be right back" : "Back soon"
        case .update: "Time to update"
        }
    }

    private var message: String {
        switch block {
        case .maintenance(let message, _, _), .update(let message, _): message
        }
    }
}
