import SwiftUI

/// The first screen a new person sees. It carries on from the splash: same warm colour, same Sprout, same rounded type.
struct WelcomeView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var cloud: CloudBackup
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var moves = SproutMoves()
    @State private var slide: Slide? = .hello
    @State private var showOnboarding = false
    @State private var showRestore = false
    @State private var offerCloud = false
    @State private var offered = false
    @State private var chooseBackup = false
    @State private var cloudFailed = false

    /// What the backup in iCloud holds, when there is one this version can read.
    private var cloudSummary: String? { cloud.copy.flatMap { store.describeBackup($0.data) } }

    private enum Slide: Int, CaseIterable, Identifiable {
        case hello, plan, cook
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .hello: "Eat better. Spend smarter."
            case .plan: "Know exactly what to eat."
            case .cook: "Cook it, step by step."
            }
        }
        var text: String {
            switch self {
            case .hello: "Hi, I'm Sprout! I'll help you eat for your goal without a big grocery bill."
            case .plan: "A plan built around your goal, your tastes and the food you can't eat."
            case .cook: "One small step at a time, with timers. No skills needed."
            }
        }
        /// Where the background starts. The first matches the splash, so the app opens without a jump.
        var glow: Color {
            switch self {
            case .hello: Color("SplashBackground")
            case .plan: Color(hex: 0xA9E2BF)
            case .cook: Color(hex: 0xC9C3FA)
            }
        }
        var fade: Color {
            switch self {
            case .hello: .butter
            case .plan: .mint
            case .cook: .lilac
            }
        }
    }

    private var current: Slide { slide ?? .hello }

    var body: some View {
        VStack(spacing: 0) {
            Text("Bunny Plate")
                .font(.system(.title2, design: .rounded, weight: .black))
                .accessibilityAddTraits(.isHeader)
                .risesAfterSplash(0)
                .padding(.top, 12)

            GeometryReader { area in
                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        ForEach(Slide.allCases) { page($0, area.size) }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $slide)
                .scrollIndicators(.hidden)
            }

            HStack(spacing: 8) {
                ForEach(Slide.allCases) { s in
                    Capsule().fill(Color.ink.opacity(s == current ? 1 : 0.2)).frame(width: s == current ? 22 : 8, height: 8)
                }
            }
            .padding(.vertical, 16)
            .accessibilityHidden(true)
            .risesAfterSplash(3)

            VStack(spacing: 4) {
                Button(store.onboardingStep > 0 ? "Continue setup" : "Get started") { showOnboarding = true }
                    .buttonStyle(.primary)
                Button("I have a backup") { if cloudSummary != nil { chooseBackup = true } else { showRestore = true } }
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
            }
            .padding(.horizontal, 20)
            .risesAfterSplash(4)
        }
        .foregroundStyle(Color.ink)
        .background {
            LinearGradient(colors: [current.glow, current.fade], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.7)).ignoresSafeArea()
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: current)
        .fullScreenCover(isPresented: $showOnboarding) { OnboardingView() }
        .modifier(RestoreBackup(isPresented: $showRestore))
        // On a new phone the backup can take a moment to arrive from iCloud. Wait for the splash, then offer it once.
        .task(id: cloud.copy) {
            guard cloudSummary != nil, !offered else { return }
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, !offered, !showOnboarding, !showRestore, !chooseBackup else { return }
            offered = true
            offerCloud = true
        }
        .alert("Welcome back!", isPresented: $offerCloud) {
            Button("Restore my backup") { restoreFromCloud() }
            Button("Start fresh", role: .cancel) {}
        } message: {
            Text("Your iCloud has a backup. \(cloudSummary ?? "")")
        }
        .confirmationDialog("Which backup?", isPresented: $chooseBackup, titleVisibility: .visible) {
            Button("From iCloud, \(cloud.copy?.date.formatted(date: .abbreviated, time: .omitted) ?? "")") { restoreFromCloud() }
            Button("From a file") { showRestore = true }
        }
        .alert("That backup can't be read", isPresented: $cloudFailed) { Button("OK") {} } message: { Text("Update Bunny Plate and try again.") }
    }

    private func restoreFromCloud() { if !cloud.restore(to: store) { cloudFailed = true } }

    /// The words and tiles always show in full. Sprout takes the height that is left, so the page doesn't scroll.
    /// Only very large text, which can't fit beside even a small Sprout, still scrolls.
    private func page(_ s: Slide, _ size: CGSize) -> some View {
        ViewThatFits(in: .vertical) {
            VStack(spacing: 14) {
                GeometryReader { left in
                    picture(s, min(size.width * 0.8, size.height * 0.54, left.size.height))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(minHeight: 96, idealHeight: 96, maxHeight: size.height * 0.54)
                words(s)
            }
            .frame(maxHeight: .infinity, alignment: .top)
            ScrollView {
                VStack(spacing: 14) {
                    picture(s, 120)
                    words(s)
                }
            }
            .scrollIndicators(.hidden)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20)
        .frame(width: size.width, height: size.height, alignment: .top)
        .id(s)
    }

    private func words(_ s: Slide) -> some View {
        VStack(spacing: 14) {
            Text(s.title).font(.system(.largeTitle, design: .rounded, weight: .black)).risesAfterSplash(0)
            Text(s.text).font(.system(.body, design: .rounded, weight: .medium)).opacity(0.75).risesAfterSplash(1)
            proof(s).padding(.top, 4).risesAfterSplash(2)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private func picture(_ s: Slide, _ size: CGFloat) -> some View {
        switch s {
        case .hello: SproutMovesView(moves: moves, scene: .couch, size: size).onAppear { moves.show(.couch) }.splashLandsHere()
        case .plan: SproutClipView(.shopping, size: size)
        case .cook: SproutClipView(.cooking, size: size)
        }
    }

    /// A small real piece of the app under each promise.
    @ViewBuilder private func proof(_ s: Slide) -> some View {
        switch s {
        case .hello:
            HStack(spacing: 8) {
                tag("target", "Your goal")
                tag("dollarsign.circle.fill", "Your budget")
                tag("heart.fill", "Your taste")
            }
        case .plan:
            HStack(spacing: 8) {
                meal("yogurt-bowl", "Breakfast")
                meal("chicken-rice", "Lunch")
                meal("salmon-traybake", "Dinner")
            }
        case .cook:
            HStack(spacing: 8) {
                tag("list.number", "Small steps")
                tag("timer", "Timers")
                tag("hand.thumbsup.fill", "Beginner easy")
            }
        }
    }

    private func tag(_ symbol: String, _ text: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Color(hex: 0xB85A00)).frame(height: 26).accessibilityHidden(true)
            label(text)
        }
        .modifier(Tile())
    }

    private func meal(_ photo: String, _ text: String) -> some View {
        VStack(spacing: 6) {
            FoodTile(emoji: "🍽️", photo: photo, size: 56)
            label(text)
        }
        .modifier(Tile())
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.system(.footnote, design: .rounded, weight: .bold)).lineLimit(2).minimumScaleFactor(0.7)
    }

    private struct Tile: ViewModifier {
        func body(content: Content) -> some View {
            content
                .padding(.vertical, 12).padding(.horizontal, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }
}
