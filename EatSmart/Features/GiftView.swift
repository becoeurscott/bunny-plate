import AudioToolbox
import StoreKit
import SwiftUI

/// A present with a ribbon. The lid flies off when it opens.
struct GiftBox: View {
    var open = false
    var size: CGFloat = 44

    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.09, style: .continuous).fill(LinearGradient(colors: [Color(hex: 0xFF9A3D), .carrot], startPoint: .top, endPoint: .bottom))
                Rectangle().fill(Color.lavender).frame(width: size * 0.16)
            }
            .frame(width: size * 0.78, height: size * 0.5)
            VStack(spacing: -size * 0.03) {
                HStack(spacing: -size * 0.04) { loop(-28); loop(28) }
                ZStack {
                    RoundedRectangle(cornerRadius: size * 0.07, style: .continuous).fill(Color(hex: 0xFFA552))
                    Rectangle().fill(Color.lavender).frame(width: size * 0.16)
                }
                .frame(width: size * 0.92, height: size * 0.2)
            }
            .offset(x: open ? size * 0.5 : 0, y: open ? -size * 1.3 : -size * 0.46)
            .rotationEffect(.degrees(open ? 50 : 0))
            .opacity(open ? 0 : 1)
        }
        .frame(width: size, height: size, alignment: .bottom)
        .accessibilityHidden(true)
    }

    private func loop(_ angle: Double) -> some View {
        Ellipse().strokeBorder(Color.lavender, lineWidth: size * 0.075).frame(width: size * 0.3, height: size * 0.2).rotationEffect(.degrees(-angle))
    }
}

/// Swings like a bell.
private struct Jingle: ViewModifier {
    let trigger: Int
    let strength: Double
    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, angle in
            view.rotationEffect(.degrees(angle), anchor: .bottom)
        } keyframes: { _ in
            KeyframeTrack {
                for turn in [1.0, -1, 0.8, -0.7, 0.45, -0.25, 0] { CubicKeyframe(turn * strength, duration: 0.09) }
            }
        }
    }
}

enum Bells {
    private static let id: SystemSoundID = {
        var id: SystemSoundID = 0
        if let url = Bundle.main.url(forResource: "jingle", withExtension: "wav") { AudioServicesCreateSystemSoundID(url as CFURL, &id) }
        return id
    }()
    /// Silent when the phone is on silent.
    static func ring() { AudioServicesPlaySystemSound(id) }
}

func clock(_ end: Date, _ now: Date) -> String {
    let left = max(0, Int(end.timeIntervalSince(now).rounded(.up)))
    return String(format: "%d:%02d", left / 60, left % 60)
}

/// The gift in the paywall's corner. It jingles now and then, and rings when tapped.
struct GiftButton: View {
    let ends: Date?
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shakes = 0
    @State private var strength = 9.0

    var body: some View {
        Button {
            Bells.ring()
            strength = 20
            if !reduceMotion { shakes += 1 }
            Task {
                try? await Task.sleep(for: .seconds(reduceMotion ? 0 : 0.55))
                action()
                strength = 9
            }
        } label: {
            VStack(spacing: 3) {
                GiftBox(size: 50).modifier(Jingle(trigger: shakes, strength: strength))
                TimelineView(.periodic(from: .now, by: 1)) { time in
                    Text(ends.map { clock($0, time.date) } ?? "Gift").monospacedDigit()
                        .font(.system(.caption, design: .rounded, weight: .heavy))
                        .padding(.horizontal, 8).padding(.vertical, 2).background(.white, in: Capsule())
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(weight: .medium), trigger: shakes) { _, _ in strength > 9 }
        .accessibilityLabel(ends == nil ? "Open your gift" : "Your gift price, for a few minutes")
        .task {
            while !reduceMotion, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                if strength == 9 { shakes += 1 }
            }
        }
    }
}

struct GiftView: View {
    @ObservedObject var gift: Gift
    let offer: Product
    @EnvironmentObject private var subscription: Subscription
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var email = ""
    @State private var code = ""
    @State private var busy = false
    @State private var problem: String?
    @State private var showPrivacy = false
    @State private var shakes = 0
    @State private var open = false
    @State private var party = false
    /// The price: the usual one alone, then crossed out, then the gift price.
    @State private var crossed = false
    @State private var revealed = false
    @FocusState private var focus: Gift.Step?

    private var usual: String { subscription.products[.monthly]?.displayPrice ?? "" }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                GiftBox(open: open || gift.step == .over, size: 120).modifier(Jingle(trigger: shakes, strength: 14)).padding(.top, 44)
                switch gift.step {
                case .price: price
                case .over: over
                default: form
                }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20).padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(Color.ink)
        .background(LinearGradient(colors: [Color("SplashBackground"), Color(hex: 0xFFEDBD)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.7)).ignoresSafeArea())
        .overlay { if party && !reduceMotion { Confetti().ignoresSafeArea().allowsHitTesting(false) } }
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.subheadline.weight(.heavy)).frame(width: 34, height: 34)
                    .background(.white.opacity(0.65), in: Circle()).frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain).disabled(busy).accessibilityLabel("Close").padding(12)
        }
        .animation(.snappy(duration: 0.4), value: gift.step)
        .interactiveDismissDisabled(busy)
        .sheet(isPresented: $showPrivacy) { PrivacyView() }
        .onAppear {
            // Coming back during the five minutes: straight to the price.
            if gift.step == .price { crossed = true; revealed = true; open = true }
        }
        .task {
            while !Task.isCancelled {
                if !busy { withAnimation { gift.finishIfOver() } }
                try? await Task.sleep(for: .seconds(0.5))
            }
        }
    }

    // MARK: Email, code, terms

    private var form: some View {
        VStack(spacing: 14) {
            Text("Claim your offer").font(.system(.title, design: .rounded, weight: .black))
            Text(gift.step == .email ? "Enter your email and we'll send you a code to open it."
                 : gift.step == .code ? "We sent a 6-digit code to \(gift.email)." : "Your email is confirmed. One last step.")
                .font(.callout.weight(.medium)).opacity(0.75)

            TextField("", text: $email, prompt: Text("Your email").foregroundStyle(Color.ink.opacity(0.5)))
                .textContentType(.emailAddress).keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
                .focused($focus, equals: .email).submitLabel(.send).onSubmit { send() }
                .disabled(gift.step != .email || busy)
                .accessibilityLabel("Your email")
                .modifier(Field(done: gift.step != .email))

            if gift.step != .email {
                TextField("", text: $code, prompt: Text("6-digit code").foregroundStyle(Color.ink.opacity(0.5)))
                    .textContentType(.oneTimeCode).keyboardType(.numberPad)
                    .focused($focus, equals: .code)
                    .disabled(gift.step != .code) // not while checking: that would close the keyboard after a wrong code
                    .accessibilityLabel("6-digit code")
                    .modifier(Field(done: gift.step == .terms))
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onChange(of: code) {
                        code = String(code.filter { ("0"..."9").contains($0) }.prefix(6))
                        if code.count == 6 { verify() }
                    }
            }
            if let problem {
                Label(problem, systemImage: "exclamationmark.circle.fill").font(.footnote.weight(.semibold)).foregroundStyle(Color(hex: 0xA3271B))
            }
            switch gift.step {
            case .email:
                button("Send my code") { send() }.disabled(email.isEmpty)
            case .code:
                button("Check code") { verify() }.disabled(code.count < 6)
                HStack(spacing: 24) {
                    Button("Send a new code") { send() }
                    Button("Change email") { problem = nil; code = ""; withAnimation(.snappy) { gift.changeEmail() }; focus = .email }
                }
                .font(.subheadline.weight(.bold)).frame(minHeight: 44).disabled(busy)
            default:
                button("I accept the terms of use") { accept() }.transition(.move(edge: .top).combined(with: .opacity))
                Text("Your gift price then lasts 5 minutes.").font(.footnote.weight(.semibold)).opacity(0.75)
            }
            VStack(spacing: 6) {
                Text("We use your email only to send this code and to give one gift per person.").fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 18) {
                    Link("Terms of use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    Button("Privacy") { showPrivacy = true }
                }
                .fontWeight(.bold)
            }
            .font(.caption).opacity(0.8)
        }
    }

    private struct Field: ViewModifier {
        let done: Bool
        func body(content: Content) -> some View {
            HStack {
                content.font(.headline).multilineTextAlignment(.leading)
                if done { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.brand).accessibilityLabel("Done") }
            }
            .padding(16).background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func button(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { if busy { ProgressView().tint(.white) } else { Text(title) } }
            .buttonStyle(.primary).allowsHitTesting(!busy)
    }

    // MARK: Price

    private var price: some View {
        VStack(spacing: 14) {
            Text(revealed ? "Your gift price" : "Opening your gift…").font(.system(.title, design: .rounded, weight: .black))
            VStack(spacing: 4) {
                Text("\(usual)/month").font(.system(revealed ? .title3 : .largeTitle, design: .rounded, weight: .black))
                    .overlay {
                        Capsule().fill(Color(hex: 0xD6402B)).frame(height: 4)
                            .scaleEffect(x: crossed ? 1 : 0, anchor: .leading).rotationEffect(.degrees(-5))
                    }
                    .opacity(revealed ? 0.6 : 1)
                    .accessibilityLabel("Usually \(usual) a month")
                if revealed {
                    Text("\(offer.displayPrice)/month").font(.system(size: 46, weight: .black, design: .rounded)).minimumScaleFactor(0.6).lineLimit(1)
                        .transition(.scale(scale: 0.3).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 100).padding(16)
            .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            if revealed, let ends = gift.ends {
                TimelineView(.periodic(from: .now, by: 1)) { time in
                    Label("Ends in \(clock(ends, time.date))", systemImage: "timer").monospacedDigit()
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                        .padding(.horizontal, 16).padding(.vertical, 9).background(Color.lavender, in: Capsule())
                }
                button("Get it for \(offer.displayPrice) a month") { buy() }
                Text("\(offer.displayPrice) a month, starting today, with no free trial. Renews at this price until you cancel, any time in your iPhone settings.")
                    .font(.caption).opacity(0.8).fixedSize(horizontal: false, vertical: true)
                if let problem { Text(problem).font(.footnote.weight(.semibold)).foregroundStyle(Color(hex: 0xA3271B)) }
                Button("No thanks") { dismiss() }.font(.subheadline.weight(.bold)).frame(minHeight: 44).disabled(busy)
            }
        }
    }

    private var over: some View {
        VStack(spacing: 14) {
            Text("Your gift has ended").font(.system(.title, design: .rounded, weight: .black))
            Text("The five minutes are up. The usual plans are still here, with 7 days free for new members.").font(.callout.weight(.medium)).opacity(0.75)
            Button("See the plans") { dismiss() }.buttonStyle(.primary)
        }
    }

    // MARK: Actions

    private func run(_ work: @escaping () async throws -> Void) {
        guard !busy else { return }
        busy = true
        problem = nil
        Task {
            do { try await work() } catch { withAnimation { problem = error.localizedDescription } }
            busy = false
        }
    }

    private func send() {
        run {
            defer { if gift.step == .code { focus = .code } }
            let step = gift.step
            try await gift.send(to: step == .email ? email : gift.email)
            code = ""
        }
    }

    private func verify() {
        guard code.count == 6 else { return }
        run {
            do { try await gift.verify(code) } catch { code = ""; throw error }
            focus = nil
        }
    }

    private func accept() {
        run {
            try await gift.accept()
            await reveal()
        }
    }

    private func reveal() async {
        func pause(_ s: Double) async { try? await Task.sleep(for: .seconds(reduceMotion ? 0 : s)) }
        crossed = false; revealed = false
        Bells.ring()
        if !reduceMotion { shakes += 1 }
        await pause(0.5)
        withAnimation(.easeOut(duration: 0.6)) { open = true }
        party = true
        await pause(0.6)
        withAnimation(.easeOut(duration: 0.35)) { crossed = true }
        await pause(0.5)
        withAnimation(.bouncy(duration: 0.5, extraBounce: 0.15)) { revealed = true }
        Task { try? await Task.sleep(for: .seconds(4)); withAnimation { party = false } }
    }

    private func buy() {
        guard let ends = gift.ends, ends > Date() else { return gift.finishIfOver() }
        run {
            do {
                switch try await subscription.buy(offer) {
                case .bought: dismiss()
                case .waiting: problem = "Waiting for approval. The app opens as soon as it's approved."
                case .cancelled: break
                }
            } catch { throw Gift.Problem(errorDescription: "The purchase didn't go through. Please try again.") }
        }
    }
}
