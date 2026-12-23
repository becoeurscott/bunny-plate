import Foundation

/// How long someone follows the plan, worked out from their own numbers.
struct ProgramEstimate: Equatable {
    var days: Int
    var reason: String
}

struct ProgramPhase: Equatable {
    var number: Int
    var name: String
    var detail: String
}

/// A food the person had instead of a suggestion. Numbers are their own estimate.
struct OwnMeal: Codable, Hashable {
    var name: String
    var kcal: Int
    var protein: Int
}

enum ProgramEngine {
    static let maxDays = 364

    static func estimate(for p: Profile) -> ProgramEstimate {
        let t = NutritionEngine.targets(for: p)
        if let weeks = t.weeksToGoal {
            let days = min(max(weeks * 7, 28), maxDays)
            let pace = "about \(p.unit.pace(abs(p.targetWeightKg - p.weightKg) / Double(weeks))) a week"
            if weeks * 7 > maxDays {
                return ProgramEstimate(days: days, reason: "Going from \(p.unit.weight(p.weightKg)) to \(p.unit.weight(p.targetWeightKg)) at \(pace) takes over a year, so this is your first stage. We work it out again after that.")
            }
            return ProgramEstimate(days: days, reason: "Going from \(p.unit.weight(p.weightKg)) to \(p.unit.weight(p.targetWeightKg)) at \(pace) takes about \(weeks) week\(weeks == 1 ? "" : "s").")
        }
        switch p.goal {
        case .performance:
            return ProgramEstimate(days: 56, reason: "Fuelling for performance isn't about reaching a weight, so we start with an 8-week block.")
        case .recomp:
            return ProgramEstimate(days: 84, reason: "Recomposition is slow and the scale barely moves, so we start with a 12-week block.")
        case .muscle, .fatLoss:
            return ProgramEstimate(days: 84, reason: "Your goal weight doesn't give us a timeline, so we start with a 12-week block.")
        }
    }

    /// Three phases, each a third of the plan. `day` starts at 0.
    static func phase(goal: Goal, day: Int, total: Int) -> ProgramPhase {
        let index = min(max(day, 0) * 3 / max(total, 1), 2)
        let names: [(String, String)]
        switch goal {
        case .muscle:
            names = [("Fuel up", "Get used to eating a little more, with protein at every meal."),
                     ("Grow", "Steady extra calories to back up your training."),
                     ("Lock it in", "Make your best meals a habit that lasts.")]
        case .fatLoss:
            names = [("Fresh start", "Filling, high-fibre meals so the change feels easy."),
                     ("Find your rhythm", "A steady, gentle deficit without going hungry."),
                     ("Keep it", "Practise eating in a way you can keep up.")]
        case .recomp:
            names = [("Protein first", "Build every meal around a good protein source."),
                     ("Train and fuel", "Eat to train well while your calories stay level."),
                     ("Fine-tune", "Keep what works for you and drop what doesn't.")]
        case .performance:
            names = [("Fill the tank", "Enough carbs to turn up to training with energy."),
                     ("Push", "More fuel around your hardest sessions."),
                     ("Peak", "Familiar meals, good recovery, no surprises.")]
        }
        return ProgramPhase(number: index + 1, name: names[index].0, detail: names[index].1)
    }

    static func tip(goal: Goal, day: Int) -> String {
        let tips: [String]
        switch goal {
        case .muscle:
            tips = ["Not very hungry? Drinking milk or a smoothie is an easy way to eat more.",
                    "Spread your protein over the day instead of saving it all for dinner.",
                    "Cook double tonight and tomorrow's lunch is sorted.",
                    "A snack before training can make the session feel easier.",
                    "Rest days count too. Your muscles still need food.",
                    "Add a spoon of olive oil or peanut butter for easy extra energy."]
        case .fatLoss:
            tips = ["Start with the vegetables on your plate. They fill you up.",
                    "Hungry between meals? Try a glass of water first, then a real snack if you still are.",
                    "One bigger meal doesn't undo your week. Just carry on.",
                    "Eating slowly gives your body time to notice it's full.",
                    "Beans and lentils are cheap, filling and full of fibre.",
                    "Weigh in once or twice a week. Single days jump around."]
        case .recomp:
            tips = ["Pick your protein first, then build the meal around it.",
                    "The scale may not move. How your clothes fit tells you more.",
                    "Try to lift a little more than last week, even one extra rep.",
                    "Leftover chicken or tofu makes tomorrow easy.",
                    "Good sleep helps your body use the food you eat.",
                    "Frozen vegetables are just as useful as fresh ones."]
        case .performance:
            tips = ["Have carbs in the few hours before a hard session.",
                    "Eat something with carbs and protein after training.",
                    "Drink through the day, not only while you train.",
                    "On lighter days it's fine to eat a little less.",
                    "Don't try new foods right before an important session.",
                    "Rice, oats and pasta are cheap fuel. Keep them in the cupboard."]
        }
        return tips[max(day, 0) % tips.count]
    }

    /// Most fibre to plan in a day: the usual 14 g per 1,000 kcal plus some room, between 35 and 50 g.
    static func fiberLimit(calories: Int) -> Double { min(max(Double(calories) * 0.014 * 1.2, 35), 50) }

    /// How well a recipe suits a goal. Used only to order suggestions, never to forbid one.
    static func fit(_ r: Recipe, goal: Goal) -> Double {
        let k = Double(max(r.kcal, 1))
        let protein = Double(r.protein) * 4 / k, carbs = Double(r.carbs) * 4 / k, fiber = min(Double(r.fiber) * 10 / k, 0.2) // more than this isn't better
        switch goal {
        case .muscle: return protein
        case .fatLoss: return protein * 0.6 + fiber * 1.5
        case .recomp: return protein + fiber * 0.3
        case .performance: return carbs * 0.8 + protein * 0.4
        }
    }

    /// The goal, adjusted for how someone lives.
    static func fit(_ r: Recipe, for p: Profile) -> Double {
        var score = fit(r, goal: p.goal)
        let minutes = Double(r.totalTime)
        switch p.persona {
        case .solo: score -= minutes / 60 * 0.15 + Double(r.steps.count) * 0.02 + (r.difficulty == .beginner ? 0 : 0.2)
        case .busy: score -= minutes / 60 * 0.6
        case .saver: score -= r.costPerServing / Double(max(r.kcal, 1)) * 60
        case .athlete, .foodie, nil: break
        }
        if p.style == .minimal { score -= Double(r.cook) / 60 * 1.2 }
        return score
    }
}

struct WeightJourney: Equatable {
    var start: Double
    var now: Double
    var target: Double

    var progress: Double { min(max((now - start) / (target - start), 0), 1) }
    var reached: Bool { target > start ? now >= target : now <= target }
    var toGo: Double { abs(target - now) }
    var wrongWay: Bool { target > start ? now < start - 0.2 : now > start + 0.2 }
}
