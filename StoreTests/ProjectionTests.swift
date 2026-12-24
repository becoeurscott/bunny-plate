import XCTest
@testable import EatSmart

@MainActor
final class ProjectionTests: XCTestCase {
    private func person(_ kg: Double, to target: Double, goal: Goal) -> Profile {
        var p = Profile()
        p.weightKg = kg; p.targetWeightKg = target; p.goal = goal
        return p
    }

    func testLineMatchesThePlanAndEndsAtTheGoal() throws {
        for p in [person(75, to: 70, goal: .fatLoss), person(70, to: 75, goal: .muscle), person(75, to: 74.5, goal: .fatLoss)] {
            let line = try XCTUnwrap(NutritionEngine.projection(for: p))
            XCTAssertEqual(line.weeks, NutritionEngine.targets(for: p).weeksToGoal)
            XCTAssertEqual(line.weights.first, p.weightKg)
            XCTAssertEqual(line.last, p.targetWeightKg)
            XCTAssertTrue(line.reachesGoal)
            for (a, b) in zip(line.weights, line.weights.dropFirst()) {
                XCTAssertEqual(b > a, p.goal == .muscle, "always moves towards the goal")
                XCTAssertLessThan(abs(b - a), 0.95, "never more than about 2 lb a week")
            }
        }
    }

    func testBarsGoFromTodayToTheEnd() {
        for weeks in 1...52 {
            let stops = Projection(weights: Array(repeating: 70, count: weeks + 1), target: 70).stops
            XCTAssertEqual(stops.first, 0)
            XCTAssertEqual(stops.last, weeks)
            XCTAssertEqual(Set(stops).count, stops.count)
            XCTAssertTrue((2...6).contains(stops.count))
        }
    }

    func testSetupPagesInOrder() {
        let some = Community(userCount: 10_000)
        for who in Persona.allCases {
            var p = person(75, to: 70, goal: .fatLoss); p.persona = who
            let steps = SetupStep.all(for: p, community: some)
            XCTAssertEqual(steps.suffix(4), [.review, .results, .projection, .testimonials])
            XCTAssertEqual(steps.firstIndex(of: .future), steps.firstIndex(of: .activity).map { $0 + 1 })
            XCTAssertEqual(SetupStep.all(for: p, community: Community()).last, .projection, "nothing real to show, no testimonials page")
            p.goal = .recomp
            XCTAssertFalse(SetupStep.all(for: p, community: Community()).contains { $0 == .future || $0 == .target })
        }
    }

    func testLongGoalStopsAfterAYear() throws {
        let p = person(140, to: 80, goal: .fatLoss), line = try XCTUnwrap(NutritionEngine.projection(for: p))
        XCTAssertGreaterThan(try XCTUnwrap(NutritionEngine.targets(for: p).weeksToGoal), 52)
        XCTAssertEqual(line.weeks * 7, ProgramEngine.estimate(for: p).days)
        XCTAssertFalse(line.reachesGoal)
        XCTAssertGreaterThan(line.last, 80)
    }

    func testNoLineWithoutASafeWeightGoal() {
        XCTAssertNil(NutritionEngine.projection(for: person(75, to: 75, goal: .recomp)))
        XCTAssertNil(NutritionEngine.projection(for: person(75, to: 78, goal: .performance)))
        XCTAssertNil(NutritionEngine.projection(for: person(60, to: 50, goal: .fatLoss)), "goal below the healthy range")
        XCTAssertNil(NutritionEngine.projection(for: person(55, to: 53, goal: .fatLoss)), "already too light")
        XCTAssertNil(NutritionEngine.projection(for: person(78, to: 75, goal: .muscle)), "goal already passed")
    }
}
