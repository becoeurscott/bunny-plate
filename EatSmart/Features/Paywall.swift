import StoreKit
import SwiftUI

/// Shown after the questions, and again if a subscription ends. The only ways past it are a trial, a plan, a promo code or a restore.
struct PaywallView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var subscription: Subscription
    @State private var plan = Subscription.Plan.yearly
    @State private var busy = false
    @State private var redeeming = false
    @State private var showPrivacy = false
    @State private var message: String?
    @State private var showOffer = false
    @StateObject private var gift = Gift()

    private var product: Product? { subscription.products[plan] }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(store.profile.persona.splashDrawing).resizable().scaledToFit()
                    .frame(height: 170).accessibilityHidden(true)
                VStack(spacing: 6) {
                    Text("Your plan is ready\(store.profile.name.isEmpty ? "" : ", \(store.profile.name)")")
                        .font(.system(.title, design: .rounded, weight: .black))
                    Text(promise).font(.callout.weight(.medium)).opacity(0.75)
                }
                .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 10) {
                    perk("fork.knife", "Meals made for your goal and your kitchen")
                    perk("cart.fill", "A shopping list that watches your budget")
                    perk("flame.fill", "Step-by-step cooking, even for beginners")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                plans
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { footer }
        .overlay(alignment: .topTrailing) {
            if gift.available, let offer = subscription.offer, offer.price < (subscription.products[.monthly]?.price ?? 0) {
                GiftButton(ends: gift.ends) { showOffer = true }.disabled(busy).padding(.trailing, 14)
            }
        }
        .foregroundStyle(Color.ink)
        .background(LinearGradient(colors: [Color("SplashBackground"), Color(hex: 0xFFEDBD)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.7)).ignoresSafeArea())
        .task { await subscription.load() }
        .task { await gift.check() }
        // Takes the gift away when its time ends. While the gift is open, it does this itself.
        .task(id: gift.ends) {
            guard let ends = gift.ends else { return }
            try? await Task.sleep(for: .seconds(max(0, ends.timeIntervalSinceNow) + 0.1))
            if !Task.isCancelled, !showOffer { withAnimation { gift.finishIfOver() } }
        }
        .onChange(of: showOffer) { if !showOffer { gift.finishIfOver() } }
        .offerCodeRedemption(isPresented: $redeeming) { result in
            if case .failure = result { message = "That code didn't work. Check it and try again." }
            Task { await subscription.refresh() }
        }
        .sheet(isPresented: $showPrivacy) { PrivacyView() }
        .sheet(isPresented: $showOffer) {
            if let offer = subscription.offer { GiftView(gift: gift, offer: offer) }
        }
        .alert("Bunny Plate", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") {}
        } message: { Text(message ?? "") }
    }

    private var promise: String {
        switch store.profile.persona {
        case .solo: "Easy meals for one, no skills needed."
        case .busy: "Good food that fits a busy day."
        case .saver: "Eat well without a big grocery bill."
        case .athlete: "Food that keeps up with your training."
        case .foodie: "New things to cook, all week long."
        case nil: "Eat better. Spend smarter."
        }
    }

    private func perk(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(Color(hex: 0xB85A00)).frame(width: 24).accessibilityHidden(true)
            Text(text).font(.subheadline.weight(.semibold))
        }
    }

    @ViewBuilder private var plans: some View {
        if subscription.loadFailed {
            VStack(spacing: 10) {
                Text("The prices didn't load. Check your connection and try again.").font(.subheadline).multilineTextAlignment(.center)
                Button("Try again") { Task { await subscription.load() } }.buttonStyle(.secondary)
            }
        } else if subscription.products.isEmpty {
            ProgressView().frame(height: 140)
        } else {
            VStack(spacing: 10) {
                ForEach(Subscription.Plan.allCases, id: \.self) { p in
                    if let item = subscription.products[p] { row(p, item) }
                }
            }
        }
    }

    private func row(_ p: Subscription.Plan, _ item: Product) -> some View {
        let on = plan == p
        return Button { plan = p } label: {
            HStack(spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(p == .yearly ? "Yearly" : "Monthly").font(.system(.headline, design: .rounded, weight: .heavy))
                        if p == .yearly, let saving = subscription.yearlySaving {
                            Text("Save \(saving)%").font(.caption.weight(.heavy)).foregroundStyle(.white)
                                .padding(.horizontal, 8).padding(.vertical, 3).background(Color.brand, in: Capsule())
                        }
                    }
                    if p == .yearly {
                        Text("About \((item.price / 12).formatted(item.priceFormatStyle)) a month").font(.footnote).opacity(0.7)
                    }
                }
                Spacer(minLength: 4)
                Text("\(item.displayPrice)/\(p == .yearly ? "year" : "month")").font(.system(.headline, design: .rounded, weight: .heavy))
            }
            .padding(16)
            .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(on ? Color.ink : .clear, lineWidth: 2.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Button { buy() } label: {
                if busy { ProgressView().tint(.white) } else { Text(subscription.trialAvailable ? "Start my 7 days free" : "Subscribe") }
            }
            .buttonStyle(.primary).disabled(busy || product == nil)
            if let product {
                let price = "\(product.displayPrice) a \(plan == .yearly ? "year" : "month")"
                Text(subscription.trialAvailable
                     ? "7 days free, then \(price). Renews until you cancel. Cancel at least 24 hours before the trial ends and you pay nothing."
                     : "\(price). Renews until you cancel, any time in your iPhone settings.")
                    .font(.caption).multilineTextAlignment(.center).opacity(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("I have a promo code") { redeeming = true }.font(.subheadline.weight(.bold))
            HStack(spacing: 18) {
                Button("Restore") { restore() }
                Link("Terms", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                Button("Privacy") { showPrivacy = true }
            }
            .font(.caption.weight(.medium)).opacity(0.75)
        }
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 6)
        .background(Color(hex: 0xFFEDBD).ignoresSafeArea())
    }

    private func buy() {
        busy = true
        Task {
            defer { busy = false }
            do {
                if try await subscription.buy(plan) == .waiting { message = "Waiting for approval. The app opens as soon as it's approved." }
            } catch { message = "The purchase didn't go through. Please try again." }
        }
    }

    private func restore() {
        busy = true
        Task {
            defer { busy = false }
            do {
                if try await !subscription.restore() { message = "No active subscription was found for this Apple Account." }
            } catch StoreKitError.userCancelled {
            } catch { message = "We couldn't check your purchases. Please try again." }
        }
    }
}

struct PrivacyView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("What you enter, such as your weight, meals and budget, stays on this iPhone and in your own iPhone backups. If you look for stores, your zip code goes to Apple Maps. There is no account.")
                    Text("If you turn on iCloud backup in Profile, a copy also goes to your own iCloud. Apple stores it and we can't see it.")
                    Text("If you scan a shop receipt, your iPhone reads it. The photo isn't saved by the app or sent to us.")
                    Text("Apple handles your subscription. We never see your card or your Apple Account details.")
                    Text("If you open the gift on the subscription screen, we ask for your email address. Our server keeps it, with the time you accepted the terms, to send your code and to give each person one gift. We don't send you anything else. To have it deleted, write to contact@ebenezerdreamstudio.com.")
                    Text("Sprout's animations are downloaded from Masko, the service that makes them. As with any download, Masko's servers can see your internet address. Nothing you enter is sent to them.")
                    Text("New and corrected recipes are downloaded from our own server, which can also see your internet address. Nothing you enter is sent to it.")
                    Text("To erase your data, delete the app. If you used iCloud backup, first delete that backup in Profile. That doesn't cancel a subscription, which you do in your iPhone settings.")
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(20)
            }
            .navigationTitle("Privacy").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
