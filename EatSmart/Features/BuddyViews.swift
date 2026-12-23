import SwiftUI
import MaskoPlayer

/// Opens with the app: Sprout says hello, asks for a hand, and says thank you.
struct BuddyScreen: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var move: BuddyMove = .feed
    @State private var effort = BuddyEffort()
    @State private var taps = 0
    @State private var pulse = false
    @State private var carrots: [UUID] = []
    @State private var shown = false
    @StateObject private var sprout = SproutPlayer()
    @StateObject private var lifter = SproutLifter()
    @StateObject private var moves = SproutMoves()
    let buddy: Buddy

    private var done: Bool { effort.finished }
    private var scene: SproutMoves.Scene? {
        if done { return nil }
        if sitting { return .couch }
        if drawing != nil { return nil }
        switch move {
        case .pushup: return .push
        case .run: return .run
        case .feed, .lift: return nil
        }
    }
    /// Out of shape after days away, until your help gets him going.
    private var drawing: String? {
        let helped = move == .feed ? effort.reps >= BuddyMove.repsNeeded / 2 : taps > 0
        return helped ? nil : buddy.shape.drawing
    }
    private var sitting: Bool { buddy.onCouch && taps == 0 }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width * 1.4, geo.size.height * 0.5)
            VStack(spacing: 12) {
                HStack {
                    Spacer()
                    Button("Skip") { store.closeBuddy() }
                        .font(.headline).foregroundStyle(Color.ink)
                        .padding(.horizontal, 18).frame(minHeight: 44)
                        .background(.white.opacity(0.7), in: Capsule())
                        .opacity(done ? 0 : 1).disabled(done)
                }
                SpeechBubble(text: done ? buddy.thanks : buddy.greeting)
                    .id(done)
                    .transition(.scale(scale: 0.7, anchor: .bottom).combined(with: .opacity))
                Spacer(minLength: 0)
                ZStack(alignment: .bottom) {
                    figure(size)
                        .scaleEffect(x: pulse ? 1.05 : 1, y: pulse ? 0.93 : 1, anchor: .bottom)
                    ForEach(carrots, id: \.self) { _ in FlyingCarrot(height: size * 0.5) }
                }
                .frame(width: geo.size.width - 40, height: size)
                Spacer(minLength: 0)
                controls
            }
            .padding(.horizontal, 20).padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(shown ? 1 : 0).scaleEffect(shown || reduceMotion ? 1 : 0.92)
        }
        .background {
            LinearGradient(colors: [Color(hex: 0xFFC98A), .butter, .mint], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: help)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(0.05))
                if effort.power > 0 || effort.hold > 0 || effort.pace > 0 { withAnimation(.linear(duration: 0.05)) { effort.drain(0.05) } }
            }
        }
        .onAppear {
            move = buddy.firstMove
            withAnimation(.bouncy) { shown = true }
        }
        .onChange(of: effort.bar) {
            lifter.strain(effort.bar)
            if move == .pushup { moves.speed(effort.bar) }
        }
        .onChange(of: effort.pace) { if move == .run { moves.speed(effort.pace) } }
        .onChange(of: scene, initial: true) { if let scene { moves.show(scene) } }
        .onChange(of: lifter.lifts) { effort.overhead() }
        .onChange(of: moves.pushUps) { effort.overhead() }
        .onChange(of: done) {
            guard done else { return }
            store.helpedSprout()
            sprout.react(.celebrate)
        }
        .sensoryFeedback(.impact, trigger: taps)
        .sensoryFeedback(.success, trigger: done)
    }

    @ViewBuilder private func figure(_ size: CGFloat) -> some View {
        if let scene {
            SproutMovesView(moves: moves, scene: scene, size: size)
        } else if let drawing, !done {
            SproutDrawing(name: drawing)
                .frame(width: size, height: size)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(buddy.shape == .round ? "Sprout with a round belly" : "Sprout with skinny arms")
        } else if move == .lift && !done {
            SproutLifterView(lifter: lifter, size: size)
        } else {
            ZStack {
                if !sprout.playing { Image("Sprout").resizable().scaledToFit() }
                MaskoView(player: sprout.player).opacity(sprout.playing ? 1 : 0)
            }
            .frame(width: size, height: size)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Sprout, the Bunny Plate mascot")
        }
    }

    @ViewBuilder private var controls: some View {
        if done {
            Button("Let's go") { store.closeBuddy() }.buttonStyle(.primary)
        } else {
            VStack(spacing: 12) {
                Text(taps == 0 ? move.hint : move.count(effort.reps))
                    .font(.system(.title3, design: .rounded, weight: .heavy)).monospacedDigit()
                if move.needsSpeed {
                    ProgressView(value: effort.bar).tint(.carrot).scaleEffect(y: 3).padding(.horizontal, 30)
                        .accessibilityLabel("Power")
                    Text(effort.hold > 0 ? "Up it goes!" : taps > 0 && effort.power < 0.3 ? "Faster!" : "Fill the bar for one \(move.rep)")
                        .font(.footnote.weight(.semibold)).opacity(0.75)
                }
                HStack(spacing: 6) {
                    ForEach(0..<BuddyMove.repsNeeded, id: \.self) { n in
                        Circle().fill(n < effort.reps ? Color.brand : .white.opacity(0.7)).frame(width: 16, height: 16)
                    }
                }
                .accessibilityHidden(true)
                HStack(spacing: 8) {
                    ForEach(BuddyMove.allCases) { m in
                        Button { withAnimation(.snappy) { move = m; effort.drop() } } label: {
                            VStack(spacing: 2) {
                                Text(m.emoji).font(.title3)
                                Text(m.label).font(.system(.subheadline, design: .rounded, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                            }
                                .foregroundStyle(move == m ? .white : Color.ink)
                                .frame(maxWidth: .infinity, minHeight: 60)
                                .background(move == m ? Color.ink : .white.opacity(0.8), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(move == m ? .isSelected : [])
                    }
                }
            }
            .foregroundStyle(Color.ink)
            .accessibilityAction(named: "Help Sprout") { let before = effort.reps; for _ in 0..<4 where effort.reps == before { help() } }
        }
    }

    private func help() {
        guard !done else { return sprout.react(.celebrate) }
        taps += 1
        let rep = withAnimation(.bouncy) { effort.tap(move) }
        if !reduceMotion && move == .feed {
            withAnimation(.spring(duration: 0.12)) { pulse = true }
            withAnimation(.spring(duration: 0.3, bounce: 0.5).delay(0.12)) { pulse = false }
            let id = UUID()
            carrots.append(id)
            Task { try? await Task.sleep(for: .seconds(0.6)); carrots.removeAll { $0 == id } }
        }
        if move == .lift && rep {
            if lifter.playing { effort.followLift() }
            lifter.lift()
        }
        if move == .pushup && rep {
            if moves.ready(.push) { effort.followLift() }
            moves.pushUp()
        }
    }
}

/// Fills the screen when every meal of today is done.
struct DayWonScreen: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var sprout = SproutPlayer()
    @State private var big = false
    @State private var bounce = 0
    let day: Int

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width * 1.5, geo.size.height * 0.64)
            VStack(spacing: 10) {
                Text("Day \(day + 1) complete!")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .multilineTextAlignment(.center).minimumScaleFactor(0.6)
                Text(store.buddy.dayWon(day)).font(.system(.title3, design: .rounded, weight: .semibold)).multilineTextAlignment(.center)
                Spacer(minLength: 0)
                ZStack {
                    if !sprout.playing { Image("Sprout").resizable().scaledToFit() }
                    MaskoView(player: sprout.player).opacity(sprout.playing ? 1 : 0)
                }
                .frame(width: size, height: size)
                .scaleEffect(big || reduceMotion ? 1 : 0.3, anchor: .bottom)
                .frame(width: geo.size.width - 40)
                .onTapGesture { bounce += 1; sprout.react(.celebrate) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Sprout jumping for joy")
                Spacer(minLength: 0)
                Text("Tap Sprout to celebrate again").font(.footnote.weight(.semibold)).opacity(0.7)
                Button("Thanks, Sprout!") { store.closeDayWon() }.buttonStyle(.primary)
            }
            .foregroundStyle(Color.ink)
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background {
            LinearGradient(colors: [.amber, Color(hex: 0xFFC98A), .lilac], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .overlay { if !reduceMotion { Confetti().id(bounce).ignoresSafeArea().allowsHitTesting(false) } }
        .onAppear { withAnimation(.spring(duration: 0.7, bounce: 0.45)) { big = true } }
        .task(id: sprout.playing) {
            guard sprout.playing else { return }
            while !Task.isCancelled {
                sprout.react(.celebrate)
                try? await Task.sleep(for: .seconds(4.5))
            }
        }
        .sensoryFeedback(.success, trigger: big)
    }
}

private struct SpeechBubble: View {
    let text: String
    var body: some View {
        VStack(spacing: 0) {
            Text(text)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            Path { p in
                p.move(to: .zero); p.addLine(to: CGPoint(x: 28, y: 0)); p.addLine(to: CGPoint(x: 14, y: 16)); p.closeSubpath()
            }
            .fill(.white).frame(width: 28, height: 16)
        }
    }
}

private struct FlyingCarrot: View {
    let height: CGFloat
    @State private var up = false
    var body: some View {
        Text("🥕").font(.system(size: 46))
            .scaleEffect(up ? 0.4 : 1).opacity(up ? 0 : 1)
            .offset(x: up ? -10 : 70, y: up ? -height : 20)
            .onAppear { withAnimation(.easeOut(duration: 0.5)) { up = true } }
            .accessibilityHidden(true)
    }
}

private struct Confetti: View {
    private struct Bit { let x, delay, speed, spin, size: Double; let color: Color }
    private let start = Date()
    private let bits: [Bit] = (0..<80).map { _ in
        Bit(x: .random(in: 0...1), delay: .random(in: 0...1.4), speed: .random(in: 0.3...0.6), spin: .random(in: -5...5), size: .random(in: 8...15),
            color: [.carrot, .brand, .lavender, .white, .danger].randomElement()!)
    }
    var body: some View {
        TimelineView(.animation) { time in
            Canvas { context, size in
                let t = time.date.timeIntervalSince(start)
                for b in bits where t > b.delay {
                    let y = (t - b.delay) * b.speed * size.height - 20
                    guard y < size.height + 20 else { continue }
                    var c = context
                    c.translateBy(x: b.x * size.width + sin(t * 2 + b.spin) * 18, y: y)
                    c.rotate(by: .radians(t * b.spin))
                    c.fill(Path(roundedRect: CGRect(x: -b.size / 2, y: -b.size / 4, width: b.size, height: b.size / 2), cornerRadius: 2), with: .color(b.color))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
