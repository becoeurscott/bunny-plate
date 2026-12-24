import Foundation

/// The expected weight (kg) now and after each week of the plan.
struct Projection: Equatable {
    var weights: [Double]
    var target: Double
    var weeks: Int { weights.count - 1 }
    var last: Double { weights[weights.count - 1] }
    var reachesGoal: Bool { last == target }
    /// The weeks to show: today, about one a month (six bars at most), and the end.
    var stops: [Int] {
        let steps = min(max(weeks / 4, 2), 5, weeks)
        return (0...steps).map { $0 * weeks / steps }
    }
}

/// Deterministic nutrition estimates. These are estimates, not medical advice.
enum NutritionEngine {
    /// Extra (or fewer) calories a day at a given weight. Someone underweight can gain faster, someone with
    /// more to lose can lose faster, and everyone else goes gently. The NHS suggests 300 to 500 extra a day to gain.
    static func dailyChange(for p: Profile, tdee: Double) -> Double {
        let bmi = p.weightKg / pow(p.heightCm / 100, 2)
        let gentle = p.age < 18 || p.age >= 65
        switch p.goal {
        case .muscle:
            if bmi < 18.5 { return min(gentle ? 400 : 500, tdee * 0.25) }
            // Without training, more of a big surplus becomes fat.
            if bmi < 25 { return min(p.trainingDays >= 3 && !gentle ? 400 : 300, tdee * 0.2) }
            return min(250, tdee * 0.1)
        case .fatLoss:
            if gentle || bmi < 25 { return -min(300, tdee * 0.15) }
            return bmi < 30 ? -min(500, tdee * 0.2) : -min(600, tdee * 0.25)
        case .recomp: return 0
        case .performance: return tdee * 0.05
        }
    }

    private static func restingCalories(_ p: Profile) -> Double {
        // Mifflin-St Jeor
        10 * p.weightKg + 6.25 * p.heightCm - 5 * Double(p.age) + (p.sex == .male ? 5 : -161)
    }

    /// Conservative floor: never below what the body uses at rest, or a general minimum.
    private static func lowest(_ p: Profile, bmr: Double) -> Double { max(bmr, p.sex == .male ? 1500 : 1200) }

    /// Weeks to the goal weight, one week at a time, because the pace changes as the weight does.
    static func weeks(for p: Profile) -> Int? { path(for: p).map { $0.count - 1 } }

    /// The weight now and after each week, up to the goal weight.
    private static func path(for p: Profile) -> [Double]? {
        var now = p, weights = [p.weightKg]
        let gaining = p.targetWeightKg > p.weightKg
        for _ in 1...520 {
            let bmr = restingCalories(now), tdee = bmr * multiplier(now)
            let eaten = max(tdee + dailyChange(for: now, tdee: tdee), lowest(now, bmr: bmr))
            let change = (eaten - tdee) * 7 / 7700 // about 7,700 kcal per kg
            guard abs(change) > 0.05, (change > 0) == gaining else { return nil }
            now.weightKg += change
            if gaining ? now.weightKg >= p.targetWeightKg - 0.05 : now.weightKg <= p.targetWeightKg + 0.05 {
                // The last week usually isn't needed in full, so that bit is spread over all the weeks.
                let share = (p.targetWeightKg - p.weightKg) / (now.weightKg - p.weightKg)
                return weights.map { p.weightKg + ($0 - p.weightKg) * share } + [p.targetWeightKg]
            }
            weights.append(now.weightKg)
        }
        return nil
    }

    /// What the plan could lead to, up to a year ahead. Nil when the goal has no weight or no safe timeline.
    static func projection(for p: Profile) -> Projection? {
        guard targets(for: p).weeksToGoal != nil, let all = path(for: p) else { return nil }
        return Projection(weights: Array(all.prefix(ProgramEngine.maxDays / 7 + 1)), target: p.targetWeightKg)
    }

    private static func multiplier(_ p: Profile) -> Double { min(p.activity.multiplier + 0.035 * Double(p.trainingDays), 1.9) }

    static func targets(for p: Profile) -> Targets {
        var t = Targets()
        let bmr = restingCalories(p)
        let tdee = bmr * multiplier(p)

        // A BMI of 18.5 is the usual lower edge of the healthy range.
        let healthyMin = 18.5 * pow(p.heightCm / 100, 2)
        let tooLight = p.goal == .fatLoss && p.weightKg <= healthyMin

        var calories = tooLight ? tdee : tdee + dailyChange(for: p, tdee: tdee)
        let floor = lowest(p, bmr: bmr)
        if calories < floor {
            calories = floor
            t.notes.append("Your target was raised to a safe minimum. A steeper deficit should be supervised by a professional.")
        }

        let proteinPerKg: Double
        switch p.goal {
        case .muscle: proteinPerKg = 1.8
        case .fatLoss, .recomp: proteinPerKg = 2.0
        case .performance: proteinPerKg = 1.6
        }
        let protein = proteinPerKg * p.weightKg
        let fat = max(calories * 0.27 / 9, 0.6 * p.weightKg)
        let carbs = max((calories - protein * 4 - fat * 9) / 4, 50)

        t.bmr = Int(bmr.rounded())
        t.tdee = Int(tdee.rounded())
        t.calories = Int((calories / 10).rounded() * 10)
        t.protein = Int(protein.rounded())
        t.fat = Int(fat.rounded())
        t.carbs = Int(carbs.rounded())

        let diff = p.targetWeightKg - p.weightKg
        let lowTarget = p.goal == .fatLoss && p.targetWeightKg < healthyMin
        if tooLight {
            t.notes.append("Your weight is already at the low end of the healthy range, so we don't cut calories. Please talk to a doctor or dietitian before trying to lose weight.")
        } else if lowTarget {
            t.notes.append("That goal weight is below the healthy range for your height, so we don't plan towards it.")
        }
        if p.goal == .muscle || p.goal == .fatLoss, !tooLight, !lowTarget, abs(diff) >= 0.5 { t.weeksToGoal = weeks(for: p) }
        if p.goal == .muscle, p.weightKg < healthyMin {
            t.notes.append("Your weight is below the healthy range for your height. A doctor or dietitian can check why and help you gain safely.")
        }
        if p.age < 18 {
            t.notes.append("Bunny Plate is designed for adults. Please check a plan with a parent or professional.")
        }
        t.notes.append("These numbers are estimates, not a medical diagnosis.")
        return t
    }
}
