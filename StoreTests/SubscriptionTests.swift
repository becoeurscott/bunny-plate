import StoreKit
import StoreKitTest
import SwiftUI
import XCTest
@testable import EatSmart

@MainActor
final class SubscriptionTests: XCTestCase {
    private var session: SKTestSession!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "BunnyPlate")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
    }
    override func tearDown() async throws {
        session.clearTransactions()
        // The simulator keeps these settings after the tests. Left on, every later purchase there waits for a parent.
        session.askToBuyEnabled = false
        session.failTransactionsEnabled = false
        session.disableDialogs = false
        session.resetToDefaultState()
    }

    private func wait(_ s: Subscription, for access: Subscription.Access) async {
        for _ in 0..<80 where s.access != access { await s.refresh(); try? await Task.sleep(for: .milliseconds(100)) }
        XCTAssertEqual(s.access, access)
    }

    func testPricesTrialAndLockedAtFirst() async throws {
        let s = Subscription()
        await wait(s, for: .locked)
        await s.load()
        XCTAssertEqual(s.products[.yearly]?.price, Decimal(string: "39.99"))
        XCTAssertEqual(s.products[.monthly]?.price, Decimal(string: "6.99"))
        for p in s.products.values {
            XCTAssertEqual(p.subscription?.introductoryOffer?.paymentMode, .freeTrial)
            let period = p.subscription?.introductoryOffer?.period
            XCTAssertTrue(period?.unit == .week && period?.value == 1 || period?.unit == .day && period?.value == 7)
        }
        // The simulator can remember the trial used by an earlier test for a moment.
        for _ in 0..<20 where !s.trialAvailable { try await Task.sleep(for: .milliseconds(500)); await s.load() }
        XCTAssertTrue(s.trialAvailable)
        XCTAssertEqual(s.yearlySaving, 52)
        try snapshot(s, "paywall-new")
    }

    func testEachPlanOpensThenExpiryLocksAndTrialIsUsed() async throws {
        for plan in Subscription.Plan.allCases {
            session.clearTransactions()
            let s = Subscription()
            await wait(s, for: .locked)
            await s.load()
            let outcome = try await s.buy(plan)
            XCTAssertEqual(outcome, .bought)
            XCTAssertEqual(s.access, .open)
            await s.refresh()
            XCTAssertEqual(s.access, .open, "a check right after paying must not lock")
            try await Task.sleep(for: .seconds(5))
            XCTAssertEqual(s.access, .open, "still open once Apple's list has caught up")
            let relaunched = Subscription()
            await wait(relaunched, for: .open)
            try session.expireSubscription(productIdentifier: plan.rawValue)
            await wait(s, for: .locked)
            await s.load()
            XCTAssertFalse(s.trialAvailable, "one trial per person")
            if plan == .yearly { try snapshot(s, "paywall-returning") }
        }
    }

    func testGiftPriceOpensThenExpiryLocks() async throws {
        let s = Subscription()
        await wait(s, for: .locked)
        await s.load()
        let offer = try XCTUnwrap(s.offer)
        XCTAssertEqual(offer.price, Decimal(string: "4.99"))
        XCTAssertNil(offer.subscription?.introductoryOffer, "the offer has no free trial")
        XCTAssertEqual(s.products.count, 2, "never listed with the usual plans")
        let outcome = try await s.buy(offer)
        XCTAssertEqual(outcome, .bought)
        XCTAssertEqual(s.access, .open)
        let relaunched = Subscription()
        await wait(relaunched, for: .open)
        try session.expireSubscription(productIdentifier: Subscription.offerID)
        await wait(relaunched, for: .locked)
    }

    func testRefundLocks() async throws {
        let s = Subscription()
        await s.load()
        _ = try await s.buy(.yearly)
        XCTAssertEqual(s.access, .open)
        let id = try XCTUnwrap(session.allTransactions().first?.identifier)
        try session.refundTransaction(identifier: id)
        await wait(s, for: .locked)
    }

    func testFailedPurchaseStaysLocked() async throws {
        let s = Subscription()
        await wait(s, for: .locked)
        await s.load()
        session.failTransactionsEnabled = true
        do { _ = try await s.buy(.yearly); XCTFail("should fail") } catch {}
        session.failTransactionsEnabled = false
        await wait(s, for: .locked)
    }

    func testWaitingForAParentStaysLockedUntilApproved() async throws {
        let s = Subscription()
        await wait(s, for: .locked)
        await s.load()
        session.askToBuyEnabled = true
        let outcome = try await s.buy(.yearly)
        XCTAssertEqual(outcome, .waiting)
        await s.refresh()
        XCTAssertEqual(s.access, .locked)
        let id = try XCTUnwrap(session.allTransactions().first?.identifier)
        try session.approveAskToBuyTransaction(identifier: id)
        await wait(s, for: .open)
    }

    private func snapshot(_ s: Subscription, _ name: String, _ view: some View = PaywallView()) throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let store = AppStore(storage: DefaultsBox(UserDefaults(suiteName: "eatsmart.budtests")!), now: { Date() })
        store.profile.name = "Sam"; store.profile.persona = .saver
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view.environmentObject(store).environmentObject(s).preferredColorScheme(.light))
        window.makeKeyAndVisible()
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
        let a = XCTAttachment(image: image); a.name = name; a.lifetime = .keepAlways; add(a)
        window.isHidden = true
    }
}
