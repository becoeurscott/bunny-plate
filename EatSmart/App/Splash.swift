import SwiftUI

/// Picks up from the system launch screen, which is only the warm colour. The Sprout that fits this person
/// springs in first, the name pops in after him, then the app opens. Shown once per launch; a tap skips it.
/// On the welcome screen Sprout glides to his place there. Everywhere else it fades.
struct SplashOverlay: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = SplashPhase.covering
    @State private var showing = true
    @State private var arrived = false
    @State private var named = false
    @State private var landing: CGRect?
    /// Sprout is on his way to the welcome screen. Stays off when the splash simply fades.
    @State private var gliding = false
    let drawing: String

    func body(content: Content) -> some View {
        content
            .environment(\.splashPhase, phase)
            .onPreferenceChange(SplashPlace.self) { if phase == .covering { landing = $0 } }
            .accessibilityHidden(showing)
            .overlay {
                if showing {
                    GeometryReader { screen in splash(screen.frame(in: .global)) }
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture(perform: close)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Bunny Plate")
                        .transition(.opacity)
                }
            }
            .task {
                withAnimation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.35)) { arrived = true }
                try? await Task.sleep(for: .seconds(0.35))
                named = true
                try? await Task.sleep(for: .seconds(1.45))
                close()
            }
    }

    private func splash(_ screen: CGRect) -> some View {
        let sprout = gliding ? landing : nil
        return ZStack {
            Color("SplashBackground").opacity(gliding ? 0 : 1)
            SplashName(shown: named)
                .opacity(gliding ? 0 : 1)
                .animation(.easeOut(duration: 0.22), value: gliding)
            Image(drawing).resizable().scaledToFit()
                .frame(width: 290, height: 290)
                .scaleEffect(sprout.map { $0.width * SproutDrawing.scale / 290 } ?? 1)
                .offset(x: sprout.map { $0.midX - screen.midX } ?? 0, y: sprout.map { $0.midY - screen.midY } ?? -10)
                .scaleEffect(arrived || reduceMotion ? 1 : 0.7)
                .opacity(arrived ? 1 : 0)
        }
        .frame(width: screen.width, height: screen.height)
    }

    private func close() {
        guard phase == .covering else { return }
        guard !reduceMotion, landing != nil else {
            phase = .gone
            withAnimation(.easeInOut(duration: 0.35)) { showing = false }
            return
        }
        withAnimation(.smooth(duration: 0.75)) { gliding = true; phase = .leaving } completion: {
            // The welcome screen's own Sprout is now right behind this one.
            phase = .gone
            withAnimation(.easeOut(duration: 0.2)) { showing = false }
        }
    }
}

/// The name pops in one letter at a time, then the line under it rises.
private struct SplashName: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let shown: Bool
    private let name = Array("Bunny Plate")

    var body: some View {
        let hidden = !shown && !reduceMotion
        ZStack {
            HStack(spacing: 0) {
                ForEach(name.indices, id: \.self) { i in
                    Text(String(name[i]))
                        .scaleEffect(hidden ? 0.3 : 1, anchor: .bottom)
                        .offset(y: hidden ? 26 : 0)
                        .opacity(shown ? 1 : 0)
                        .animation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.5).delay(0.035 * Double(i)), value: shown)
                }
            }
            .font(.system(size: 48, weight: .black, design: .rounded))
            .offset(y: 176)
            Text("Eat better. Spend smarter.")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .offset(y: hidden ? 226 : 214)
                .opacity(shown ? 0.75 : 0)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.3).delay(0.5), value: shown)
        }
        .foregroundStyle(Color.ink)
        .fixedSize()
    }
}

enum SplashPhase { case covering, leaving, gone }

private struct SplashPlace: PreferenceKey {
    static let defaultValue: CGRect? = nil
    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) { value = value ?? nextValue() }
}

private struct SplashPhaseKey: EnvironmentKey { static let defaultValue = SplashPhase.gone }
extension EnvironmentValues {
    var splashPhase: SplashPhase {
        get { self[SplashPhaseKey.self] }
        set { self[SplashPhaseKey.self] = newValue }
    }
}

extension View {
    /// Where the splash's Sprout lands. Out of sight until he has.
    func splashLandsHere() -> some View { modifier(SplashLanding()) }
    /// Pops up once Sprout is nearly in his place.
    func risesAfterSplash(_ order: Int) -> some View { modifier(SplashRise(order: order)) }
}

private struct SplashLanding: ViewModifier {
    @Environment(\.splashPhase) private var phase
    func body(content: Content) -> some View {
        content
            .opacity(phase == .gone ? 1 : 0)
            .background { GeometryReader { Color.clear.preference(key: SplashPlace.self, value: $0.frame(in: .global)) } }
    }
}

private struct SplashRise: ViewModifier {
    @Environment(\.splashPhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let order: Int
    func body(content: Content) -> some View {
        let up = phase != .covering || reduceMotion
        content
            .opacity(up ? 1 : 0)
            .scaleEffect(up ? 1 : 0.85)
            .offset(y: up ? 0 : 36)
            .animation(.spring(duration: 0.5, bounce: 0.35).delay(0.5 + 0.1 * Double(order)), value: up)
    }
}

extension Persona? {
    /// Masko drawing for each kind of person. New people get the couch, like the welcome screen.
    var splashDrawing: String {
        switch self {
        case .solo: "Sprout-couch"
        case .busy: "Sprout-run"
        case .saver: "Sprout-shopping"
        case .athlete: "Sprout-training"
        case .foodie: "Sprout-cooking"
        case nil: "Sprout"
        }
    }
}
