import Foundation

/// Deterministic nutrition estimates. These are estimates, not medical advice.
enum NutritionEngine {
    static func targets(for p: Profile) -> Targets {
        var t = Targets()
        // Mifflin-St Jeor
        let base = 10 * p.weightKg + 6.25 * p.heightCm - 5 * Double(p.age)
        let bmr = base + (p.sex == .male ? 5 : -161)
        let multiplier = min(p.activity.multiplier + 0.035 * Double(p.trainingDays), 1.9)
        let tdee = bmr * multiplier

        // A BMI of 18.5 is the usual lower edge of the healthy range.
        let healthyMin = 18.5 * pow(p.heightCm / 100, 2)
        let tooLight = p.goal == .fatLoss && p.weightKg <= healthyMin

        var calories: Double
        switch p.goal {
        case .muscle: calories = tdee * 1.10
        case .fatLoss: calories = tooLight ? tdee : tdee * 0.85
        case .recomp: calories = tdee
        case .performance: calories = tdee * 1.05
        }

        // Conservative floor: never below BMR or a general minimum.
        let floor = max(bmr, p.sex == .male ? 1500 : 1200)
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

        // Timeline from the energy gap (about 7,700 kcal per kg).
        let weeklyChangeKg = (calories - tdee) * 7 / 7700
        let diff = p.targetWeightKg - p.weightKg
        let lowTarget = p.goal == .fatLoss && p.targetWeightKg < healthyMin
        if tooLight {
            t.notes.append("Your weight is already at the low end of the healthy range, so we don't cut calories. Please talk to a doctor or dietitian before trying to lose weight.")
        } else if lowTarget {
            t.notes.append("That goal weight is below the healthy range for your height, so we don't plan towards it.")
        }
        if !tooLight, !lowTarget, abs(diff) >= 0.5, abs(weeklyChangeKg) > 0.05, (diff > 0) == (weeklyChangeKg > 0) {
            t.weeksToGoal = max(1, Int((diff / weeklyChangeKg).rounded()))
        }
        if p.age < 18 {
            t.notes.append("Bunny Plate is designed for adults. Please check a plan with a parent or professional.")
        }
        t.notes.append("These numbers are estimates, not a medical diagnosis.")
        return t
    }
}
