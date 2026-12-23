import XCTest
@testable import EatSmart

@MainActor
final class RatingRequestTests: XCTestCase {
    private var box: UserDefaults!
    override func setUp() async throws { box = UserDefaults(suiteName: "rating.tests"); box.removePersistentDomain(forName: "rating.tests") }
    override func tearDown() async throws { box.removePersistentDomain(forName: "rating.tests") }

    func testWaitsForThreeGoodMoments() {
        let r = RatingRequest(saved: box, version: "1.0")
        XCTAssertFalse(r.goodMoment(planDay: 5))
        XCTAssertFalse(r.goodMoment(planDay: 5))
        XCTAssertTrue(RatingRequest(saved: box, version: "1.0").goodMoment(planDay: 5), "the count survives reopening the app")
    }

    func testNeverInTheFirstTwoDays() {
        let r = RatingRequest(saved: box, version: "1.0")
        for _ in 0..<6 { XCTAssertFalse(r.goodMoment(planDay: 0)); XCTAssertFalse(r.goodMoment(planDay: 1)) }
        XCTAssertTrue(r.goodMoment(planDay: 2))
    }

    func testAsksOncePerVersionAndRarely() {
        let start = Date()
        let first = RatingRequest(saved: box, version: "1.0")
        for _ in 0..<2 { _ = first.goodMoment(planDay: 3, now: start) }
        XCTAssertTrue(first.goodMoment(planDay: 3, now: start))
        first.asked(now: start)
        XCTAssertFalse(first.goodMoment(planDay: 200, now: start.addingTimeInterval(200 * 86_400)), "same version")
        let next = RatingRequest(saved: box, version: "1.1")
        XCTAssertFalse(next.goodMoment(planDay: 30, now: start.addingTimeInterval(119 * 86_400)), "too soon")
        XCTAssertTrue(next.goodMoment(planDay: 121, now: start.addingTimeInterval(121 * 86_400)))
    }

    func testOnlyRealGoodMomentsCount() {
        let store = AppStore(storage: DefaultsBox(box))
        store.closeDayWon()
        XCTAssertEqual(store.goodMoments, 0, "no finished day was on screen")
        store.finishedCooking()
        XCTAssertEqual(store.goodMoments, 1)
    }
}
