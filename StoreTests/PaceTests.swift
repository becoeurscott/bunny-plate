import XCTest
@testable import EatSmart

@MainActor
final class PaceTests: XCTestCase {
    private func person(_ lb: Double, to target: Double, cm: Double, goal: Goal, sex: Sex = .male, age: Int = 25, training: Int = 3) -> Profile {
        var p = Profile()
        p.units = .us; p.weightKg = lb * Units.kgPerPound; p.targetWeightKg = target * Units.kgPerPound
        p.heightCm = cm; p.goal = goal; p.sex = sex; p.age = age; p.trainingDays = training
        return p
    }
    private func perWeek(_ p: Profile) throws -> Double {
        abs(p.targetWeightKg - p.weightKg) / Units.kgPerPound / Double(try XCTUnwrap(NutritionEngine.targets(for: p).weeksToGoal))
    }

    func testUnderweightGainIsNoLongerAYear() throws {
        for p in [person(100, to: 121, cm: 170, goal: .muscle), person(100, to: 121, cm: 165, goal: .muscle, sex: .female)] {
            let days = ProgramEngine.estimate(for: p).days, t = NutritionEngine.targets(for: p)
            print("PACE 100 to 121 lb:", days, "days,", t.calories, "kcal of", t.tdee, "|", ProgramEngine.estimate(for: p).reason)
            XCTAssertLessThan(days, 200)
            XCTAssertGreaterThan(days, 120)
            XCTAssertTrue((300...510).contains(t.calories - t.tdee))
            XCTAssertTrue(t.notes.contains { $0.contains("below the healthy range") })
        }
    }

    func testPaceStaysSafeForEverybody() throws {
        for sex in Sex.allCases { for cm in [150.0, 165, 180, 195] { for age in [16, 25, 45, 70] { for training in [0, 3, 6] { for activity in Activity.allCases {
            for bmi in [16.0, 18, 21, 24, 27, 33, 42] {
                let lb = bmi * pow(cm / 100, 2) / Units.kgPerPound
                for (goal, target) in [(Goal.muscle, lb + 15), (.fatLoss, lb - 15)] {
                    var p = person(lb, to: target, cm: cm, goal: goal, sex: sex, age: age, training: training); p.activity = activity
                    let t = NutritionEngine.targets(for: p), gap = Double(t.calories - t.tdee)
                    if goal == .muscle { XCTAssertTrue((100...506).contains(gap), "\(p)") } else {
                        XCTAssertGreaterThanOrEqual(gap, -606)
                        XCTAssertGreaterThanOrEqual(t.calories, min(sex == .male ? 1500 : 1200, t.tdee) - 6)
                    }
                    if t.weeksToGoal != nil { XCTAssertLessThan(try perWeek(p), 2, "never more than 2 lb a week") }
                }
            }
        } } } } }
    }

    func testDifferentPeopleDifferentPace() throws {
        let light = try perWeek(person(100, to: 110, cm: 170, goal: .muscle)), fit = try perWeek(person(150, to: 160, cm: 175, goal: .muscle))
        XCTAssertGreaterThan(light, fit)
        XCTAssertGreaterThan(fit, try perWeek(person(150, to: 160, cm: 175, goal: .muscle, training: 1)))
        let heavy = try perWeek(person(260, to: 240, cm: 175, goal: .fatLoss)), slim = try perWeek(person(160, to: 150, cm: 175, goal: .fatLoss))
        XCTAssertGreaterThan(heavy, slim)
        print("PACE lb a week: light", light, "fit", fit, "heavy loses", heavy, "slim loses", slim)
    }

    /// A plan saved before the correction gets the new length and keeps its meals.
    func testRunningPlanGetsTheNewLength() throws {
        let box = DefaultsBox(UserDefaults(suiteName: "pace-" + UUID().uuidString)!)
        let store = AppStore(storage: box)
        store.profile = person(100, to: 121, cm: 170, goal: .muscle)
        XCTAssertTrue(store.generatePlan()); store.onboarded = true
        let right = store.programDays, meals = store.plan
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(store.backupData())) as? [String: Any])
        old["paceRules"] = nil; old["programDays"] = 357; old["programBasis"] = 357
        try box.write(JSONSerialization.data(withJSONObject: old))
        let again = AppStore(storage: box)
        XCTAssertEqual(again.programDays, right)
        XCTAssertEqual(again.plan, meals)
        XCTAssertTrue(again.restoreBackup(try JSONSerialization.data(withJSONObject: old)))
        XCTAssertEqual(again.programDays, right)
    }
}
