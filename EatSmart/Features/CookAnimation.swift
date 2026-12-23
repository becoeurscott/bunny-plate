import SwiftUI
import Lottie

/// The food and tools for one cooking step, looping. Bundled with the app, so it works offline.
struct CookAnimationView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let action: CookAction

    var body: some View {
        LottieView(animation: .named(action.file))
            .playbackMode(reduceMotion ? .paused(at: .marker("still")) : .playing(.fromProgress(0, toProgress: 1, loopMode: .loop)))
            .resizable()
            .aspectRatio(1, contentMode: .fit)
            .padding(10)
            .background(.white.opacity(0.7), in: Circle())
            .frame(minHeight: 120, maxHeight: 230)
            .id(action)
            .accessibilityHidden(true) // The step's text already says it.
    }
}

extension CookAction {
    var file: String { "cook-" + rawValue }
}
