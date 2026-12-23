import XCTest
@testable import EatSmart

@MainActor
final class CloudBackupTests: XCTestCase {
    private var suites: [String] = []
    private var icloud: DefaultsShelf!

    override func setUp() async throws { icloud = DefaultsShelf(suite()) }
    override func tearDown() async throws { suites.forEach { UserDefaults.standard.removePersistentDomain(forName: $0) }; suites = [] }

    private func suite() -> UserDefaults {
        let name = "cloudtests." + UUID().uuidString
        suites.append(name)
        return UserDefaults(suiteName: name)!
    }

    /// One phone: its own storage and settings, and the shared iCloud.
    private func phone(_ name: String?) -> (store: AppStore, cloud: CloudBackup, settings: UserDefaults) {
        let settings = suite(), store = AppStore(storage: DefaultsBox(suite()))
        if let name { store.profile.name = name; store.generatePlan(); store.onboarded = true }
        return (store, CloudBackup(shelf: icloud, settings: settings), settings)
    }

    func testNothingIsSentUntilItIsTurnedOn() {
        let a = phone("Ana")
        a.cloud.backUp(a.store)
        XCTAssertFalse(a.cloud.isOn)
        XCTAssertNil(icloud.read())
    }

    func testANewPhoneGetsEverythingBack() throws {
        let old = phone("Ana")
        old.cloud.turnOn(old.store)
        old.store.favorites = ["chicken-rice"]
        old.store.water = ["2026-12-23": 5]
        old.cloud.backUp(old.store)

        let new = phone(nil)
        XCTAssertTrue(try XCTUnwrap(new.store.describeBackup(XCTUnwrap(new.cloud.copy).data)).hasPrefix("Ana"))
        XCTAssertTrue(new.cloud.restore(to: new.store))
        XCTAssertTrue(new.store.onboarded)
        XCTAssertEqual(new.store.profile, old.store.profile)
        XCTAssertEqual(new.store.plan, old.store.plan)
        XCTAssertEqual(new.store.favorites, ["chicken-rice"])
        XCTAssertEqual(new.store.water, ["2026-12-23": 5])
        XCTAssertTrue(new.cloud.isOn)
    }

    func testTheOldPhoneStopsAndCannotOverwriteTheNewOne() {
        let old = phone("Ana")
        old.cloud.turnOn(old.store)
        let new = phone(nil)
        XCTAssertTrue(new.cloud.restore(to: new.store))
        new.store.profile.name = "Ana on the new phone"
        new.cloud.backUp(new.store)
        let kept = new.cloud.copy

        old.cloud.backUp(old.store)
        XCTAssertFalse(old.cloud.isOn)
        XCTAssertEqual(old.cloud.problem, .otherPhone)
        new.cloud.look()
        XCTAssertEqual(new.cloud.copy, kept)
    }

    func testStartingFreshLeavesTheBackupAlone() {
        let old = phone("Ana")
        old.cloud.turnOn(old.store)
        let kept = old.cloud.copy
        let new = phone("Someone else")
        new.cloud.backUp(new.store)
        XCTAssertEqual(new.cloud.copy, kept)
    }

    func testAnEmptiedAppNeverReplacesTheBackup() {
        let a = phone("Ana")
        a.cloud.turnOn(a.store)
        let kept = a.cloud.copy
        a.store.resetEverything()
        a.cloud.backUp(a.store)
        a.cloud.look()
        XCTAssertEqual(a.cloud.copy, kept)
    }

    func testItStaysOnAfterReopeningAndDeleteRemovesIt() {
        let a = phone("Ana")
        a.cloud.turnOn(a.store)
        let reopened = CloudBackup(shelf: icloud, settings: a.settings)
        XCTAssertTrue(reopened.isOn)
        reopened.delete()
        XCTAssertFalse(reopened.isOn)
        XCTAssertNil(reopened.copy)
        XCTAssertNil(icloud.read())
        reopened.backUp(a.store)
        XCTAssertNil(icloud.read())
    }

    func testItWarnsWhileSignedOutOfICloud() {
        let a = phone("Ana")
        icloud.signedIn = false
        a.cloud.look()
        XCTAssertNil(a.cloud.problem)
        a.cloud.turnOn(a.store)
        XCTAssertEqual(a.cloud.problem, .signedOut)
        icloud.signedIn = true
        a.cloud.backUp(a.store)
        XCTAssertNil(a.cloud.problem)
    }

    func testDamagedBackupIsNotOffered() {
        icloud.write(["data": Data([1, 2, 3]), "date": Date(), "phone": "x"])
        let a = phone(nil)
        XCTAssertNil(a.cloud.copy)
        XCTAssertFalse(a.cloud.restore(to: a.store))
    }

    func testAYearOfUseFits() throws {
        let a = phone("Ana")
        a.store.weights = (0..<365).map { WeightEntry(date: Date().addingTimeInterval(Double($0) * 86_400), kg: 70 + Double($0 % 17) / 10) }
        a.store.water = Dictionary(uniqueKeysWithValues: (0..<365).map { ("day-\($0)", $0 % 9) })
        a.cloud.turnOn(a.store)
        XCTAssertNil(a.cloud.problem)
        XCTAssertLessThan(try XCTUnwrap(icloud.read()?["data"] as? Data).count, CloudBackup.limit / 2)
    }
}
