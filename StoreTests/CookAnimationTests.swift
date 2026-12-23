import Lottie
import XCTest
@testable import EatSmart

final class CookAnimationTests: XCTestCase {
    func testEveryStepHasItsOwnKindOfAnimation() {
        for recipe in SampleData.builtIn {
            for step in recipe.steps { XCTAssertNotNil(step.action, "\(recipe.id): \(step.text)") }
        }
    }

    func testEveryAnimationIsBundledWithAStill() throws {
        for action in CookAction.allCases {
            let animation = try XCTUnwrap(LottieAnimation.named(action.file), action.file)
            XCTAssertNotNil(animation.progressTime(forMarker: "still"), action.file)
        }
    }
}
