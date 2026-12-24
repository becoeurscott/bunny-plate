import XCTest
@testable import EatSmart

/// Every recipe gets the big title page, also the ones that come from the server.
final class DishTitleTests: XCTestCase {
    func testNamesBreakIntoEvenLines() {
        XCTAssertEqual(DishLook.lines("Peanut Butter Overnight Oats"), ["Peanut Butter", "Overnight Oats"])
        XCTAssertEqual(DishLook.lines("Chicken & Rice Bowl"), ["Chicken", "& Rice Bowl"])
        XCTAssertEqual(DishLook.lines("Shakshuka"), ["Shakshuka"])
        XCTAssertEqual(DishLook.lines(""), [])
    }

    func testNoWordIsLost() {
        for r in SampleData.recipes {
            XCTAssertEqual(DishLook.lines(r.title).joined(separator: " "), r.title)
            XCTAssertLessThanOrEqual(DishLook.lines(r.title).count, 2)
        }
    }
}
