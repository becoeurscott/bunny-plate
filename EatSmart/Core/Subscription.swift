import StoreKit

/// Who may use the app. Apple keeps the purchase, so there is no account and it works offline.
@MainActor
final class Subscription: ObservableObject {
    enum Access { case checking, locked, open }
    enum Plan: String, CaseIterable { case yearly = "com.bunnyplate.app.yearly", monthly = "com.bunnyplate.app.monthly" }
    enum Outcome { case bought, waiting, cancelled }
    static let offerID = "com.bunnyplate.app.newyear.monthly"
    /// Set to false and release an update to end the gift offer. Don't remove the product from sale in
    /// App Store Connect: that would also stop renewals for everyone who bought it.
    static let offerOn = true

    @Published private(set) var access = Access.checking
    @Published private(set) var products: [Plan: Product] = [:]
    @Published private(set) var trialAvailable = false
    @Published private(set) var loadFailed = false
    /// The gift price. Shown only to someone who opens the gift on the paywall.
    @Published private(set) var offer: Product?
    private var updates: Task<Void, Never>?
    private var boughtAt: Date?

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["EATSMART_PAID"] == "1" { access = .open; return }
        #endif
        // Renewals, refunds, promo codes and purchases approved by a parent all arrive here.
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update { await transaction.finish() }
                await self?.refresh()
            }
        }
        Task { await refresh() }
    }
    deinit { updates?.cancel() }

    func refresh() async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["EATSMART_PAID"] == "1" { return }
        #endif
        var paid = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let t) = entitlement, Plan(rawValue: t.productID) != nil || t.productID == Self.offerID, t.revocationDate == nil { paid = true }
        }
        // Apple's list can trail a purchase by a moment: don't lock out someone who has just paid.
        if !paid, let boughtAt, Date().timeIntervalSince(boughtAt) < 3 { return }
        access = paid ? .open : .locked
    }

    func load() async {
        loadFailed = false
        let all = (try? await Product.products(for: Plan.allCases.map(\.rawValue) + (Self.offerOn ? [Self.offerID] : []))) ?? []
        offer = all.first { $0.id == Self.offerID }
        let found = all.filter { $0.id != Self.offerID }
        products = Dictionary(uniqueKeysWithValues: found.compactMap { p in Plan(rawValue: p.id).map { ($0, p) } })
        loadFailed = products.isEmpty
        if let offer = found.first(where: { $0.subscription?.introductoryOffer?.paymentMode == .freeTrial })?.subscription {
            trialAvailable = await offer.isEligibleForIntroOffer
        } else {
            trialAvailable = false
        }
    }

    func buy(_ plan: Plan) async throws -> Outcome {
        guard let product = products[plan] else { return .cancelled }
        return try await buy(product)
    }

    func buy(_ product: Product) async throws -> Outcome {
        switch try await product.purchase() {
        case .success(let result):
            let transaction = try result.payloadValue
            await transaction.finish()
            boughtAt = Date()
            access = .open
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(4))
                await self?.refresh()
            }
            return .bought
        case .pending: return .waiting
        case .userCancelled: return .cancelled
        @unknown default: return .cancelled
        }
    }

    /// True when an earlier purchase was found.
    func restore() async throws -> Bool {
        try await StoreKit.AppStore.sync() // the app has its own AppStore
        await refresh()
        return access == .open
    }

    /// How much the yearly plan saves against twelve months, in whole percent.
    var yearlySaving: Int? {
        guard let y = products[.yearly]?.price, let m = products[.monthly]?.price, m > 0 else { return nil }
        let part = NSDecimalNumber(decimal: 1 - y / (m * 12)).doubleValue
        return part >= 0.05 ? Int(part * 100) : nil
    }
}
