import SwiftUI

/// Picks up exactly where the system launch screen leaves off (same colour, same name, same place),
/// adds the Sprout that fits this person, then fades into the app. Shown once per launch; a tap skips it.
struct SplashOverlay: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showing = true
    @State private var arrived = false
    let persona: Persona?

    func body(content: Content) -> some View {
        content
            .accessibilityHidden(showing)
            .overlay {
                if showing {
                    ZStack {
                        Color("SplashBackground")
                        Image("SplashName")
                        Image(persona.splashDrawing).resizable().scaledToFit()
                            .frame(width: 290, height: 290)
                            .offset(y: -10)
                            .opacity(arrived ? 1 : 0)
                    }
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture(perform: close)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Bunny Plate")
                    .transition(.opacity)
                }
            }
            .task {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { arrived = true }
                try? await Task.sleep(for: .seconds(1.3))
                close()
            }
    }

    private func close() { withAnimation(.easeInOut(duration: 0.35)) { showing = false } }
}

extension Persona? {
    /// Masko drawing for each kind of person. New people get Sprout with his carrot.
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
