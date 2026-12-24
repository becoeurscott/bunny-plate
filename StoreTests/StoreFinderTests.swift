import XCTest
@testable import EatSmart

@MainActor
final class StoreFinderTests: XCTestCase {
    private func shop(_ name: String, _ meters: Double) -> GroceryStore { GroceryStore(name: name, address: "1 Main St", meters: meters) }

    func testZipCodes() {
        for good in ["78701", "00501"] { XCTAssertTrue(StoreFinder.isZip(good), good) }
        for bad in ["", "7870", "787011", "7870a", "٧٨٧٠١", "78 01"] { XCTAssertFalse(StoreFinder.isZip(bad), bad) }
    }

    func testNearestFirstEachOnceAndNoMoreThanFifteen() async {
        let finder = StoreFinder { _ in [self.shop("B", 900), self.shop("A", 100), self.shop("B", 900)] + (0..<30).map { self.shop("S\($0)", 1000 + Double($0)) } }
        await finder.look(near: "78701")
        XCTAssertEqual(finder.stores.prefix(3).map(\.name), ["A", "B", "S0"])
        XCTAssertEqual(finder.stores.count, 15)
        XCTAssertEqual(finder.found, "78701"); XCTAssertNil(finder.problem); XCTAssertFalse(finder.searching)
    }

    func testProblems() async {
        var asked = 0
        let empty = StoreFinder { _ in asked += 1; return [] }
        await empty.look(near: "12")
        XCTAssertEqual(empty.problem, .zip); XCTAssertEqual(asked, 0)
        await empty.look(near: "99999")
        XCTAssertEqual(empty.problem, .noStores)
        let lost = StoreFinder { _ in throw URLError(.notConnectedToInternet) }
        await lost.look(near: "78701")
        XCTAssertEqual(lost.problem, .offline); XCTAssertFalse(lost.searching)
        let unknown = StoreFinder { _ in throw StoreFinder.Problem.unknownZip }
        await unknown.look(near: "00000")
        XCTAssertEqual(unknown.problem, .unknownZip)
    }

    func testAFailedSearchClearsTheOldStores() async {
        var fail = false
        let finder = StoreFinder { _ in if fail { throw StoreFinder.Problem.offline }; return [self.shop("A", 1)] }
        await finder.look(near: "78701"); fail = true
        await finder.look(near: "10001")
        XCTAssertTrue(finder.stores.isEmpty); XCTAssertEqual(finder.found, "")
    }

    func testTheStoreIsSavedAndOldProfilesStillLoad() throws {
        let box = UserDefaults(suiteName: "stores-" + UUID().uuidString)!
        let s = AppStore(storage: DefaultsBox(box))
        s.profile.zip = "78701"; s.profile.shop = shop("A", 120)
        let again = AppStore(storage: DefaultsBox(box))
        XCTAssertEqual(again.profile.zip, "78701"); XCTAssertEqual(again.profile.shop?.name, "A")
        again.resetEverything()
        XCTAssertNil(again.profile.zip); XCTAssertNil(again.profile.shop)
        let old = try JSONEncoder().encode(Profile())
        XCTAssertFalse(String(decoding: old, as: UTF8.self).contains("\"zip\""))
        XCTAssertNil(try JSONDecoder().decode(Profile.self, from: old).shop)
    }

    func testDistances() {
        XCTAssertEqual(Units.us.distance(1609.344), "1.0 mi")
        XCTAssertEqual(Units.metric.distance(640), "0.6 km")
    }
}
