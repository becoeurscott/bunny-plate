import Foundation

/// The kind of life someone has. It decides which questions they get, which meals come first and how the plan looks.
enum Persona: String, Choice {
    case solo, busy, saver, athlete, foodie

    var label: String {
        switch self {
        case .solo: "I live alone and can't really cook"
        case .busy: "I never have time"
        case .saver: "I need to watch my money"
        case .athlete: "I train and want results"
        case .foodie: "I love cooking"
        }
    }
    var short: String {
        switch self {
        case .solo: "Easy solo cooking"
        case .busy: "Short on time"
        case .saver: "Budget first"
        case .athlete: "Training focus"
        case .foodie: "Loves cooking"
        }
    }
    var detail: String {
        switch self {
        case .solo: "Very easy food. Cook once, eat all week."
        case .busy: "Fast meals, or no cooking at all."
        case .saver: "The cheapest good meals, with prices."
        case .athlete: "Protein, carbs and fat up front."
        case .foodie: "More variety and something new each day."
        }
    }
    var emoji: String {
        switch self {
        case .solo: "🍱"
        case .busy: "⏱️"
        case .saver: "💰"
        case .athlete: "💪"
        case .foodie: "👩‍🍳"
        }
    }
    /// Only people who asked for numbers see them everywhere.
    var showsMacros: Bool { self == .athlete || self == .foodie }

    var defaultStyle: CookStyle {
        switch self {
        case .solo, .saver: .weekly
        case .busy: .minimal
        case .athlete, .foodie: .daily
        }
    }
    var defaultSkill: Skill {
        switch self {
        case .solo, .busy, .saver: .beginner
        case .athlete: .intermediate
        case .foodie: .advanced
        }
    }

    var steps: [SetupStep] {
        switch self {
        case .solo: [.persona, .about, .rhythm, .kitchen, .diet, .goal, .body, .target, .activity, .future, .budget, .review, .results, .projection, .testimonials]
        case .busy: [.persona, .about, .rhythm, .goal, .body, .target, .activity, .future, .diet, .kitchen, .budget, .review, .results, .projection, .testimonials]
        case .saver: [.persona, .about, .budget, .rhythm, .diet, .kitchen, .goal, .body, .target, .activity, .future, .review, .results, .projection, .testimonials]
        case .athlete: [.persona, .about, .goal, .body, .target, .activity, .future, .diet, .kitchen, .budget, .review, .results, .projection, .testimonials]
        case .foodie: [.persona, .about, .diet, .kitchen, .goal, .body, .target, .activity, .future, .budget, .review, .results, .projection, .testimonials]
        }
    }

    /// What Sprout says on each question.
    func line(_ step: SetupStep, goal: Goal) -> String {
        switch (step, self) {
        case (.persona, _): "Hi! Tell me about your days and I'll shape everything around them."
        case (.about, .solo): "Cooking for one can be easy. Let's sort it together."
        case (.about, .busy): "I'll keep this quick."
        case (.about, .saver): "Good food doesn't have to cost a lot."
        case (.about, .athlete): "Let's get your numbers right."
        case (.about, .foodie): "A fellow food lover! Let's start."
        case (.rhythm, .solo): "One easy cooking session, then you just heat up a box."
        case (.rhythm, .busy): "How little cooking are we talking?"
        case (.rhythm, _): "Cooking once for several days is usually the cheapest."
        case (.kitchen, .solo): "A pan and a microwave are plenty."
        case (.kitchen, .foodie): "Show me your toys."
        case (.kitchen, _): "I'll only suggest what you can actually make."
        case (.budget, .saver): "Let's start with what matters most to you."
        case (.budget, _): "I'll try to keep each week inside this."
        case (.diet, _): "Allergies are never broken. Those recipes disappear."
        case (.goal, .solo): "You don't need to know anything about nutrition."
        case (.goal, _): "What would make you happy?"
        case (.body, _): "Only used for the sums, and it stays on your phone."
        case (.target, _): goal == .muscle ? "Slow gains are the ones that stay." : "No rush. Gentle works better."
        case (.activity, .athlete): "Training days change how much fuel you need."
        case (.activity, _): "Be honest, nobody's judging."
        case (.future, _): "Take a peek ahead. This could be you!"
        case (.review, _): "Did I get you right?"
        case (.results, _), (.projection, _), (.testimonials, _): "Here we go!"
        }
    }
}

enum SetupStep: String, CaseIterable {
    case persona, about, rhythm, kitchen, diet, goal, body, target, activity, future, budget, review, results, projection, testimonials

    /// The steps that make sense for this person.
    static func all(for p: Profile, community: Community) -> [SetupStep] {
        (p.persona ?? .solo).steps.filter {
            switch $0 {
            case .target: p.goal != .recomp // no goal weight to ask about
            case .future: NutritionEngine.projection(for: p) != nil
            case .testimonials: !community.isEmpty
            default: true
            }
        }
    }
}

enum CookStyle: String, Choice {
    case weekly, daily, minimal
    var label: String {
        switch self {
        case .weekly: "Cook once for the week"
        case .daily: "Cook most days"
        case .minimal: "As little as possible"
        }
    }
    var detail: String {
        switch self {
        case .weekly: "Two easy dishes in one go. Then heat and eat."
        case .daily: "Something fresh and different each day."
        case .minimal: "No-cook and very quick meals first."
        }
    }
    var symbol: String {
        switch self {
        case .weekly: "takeoutbag.and.cup.and.straw.fill"
        case .daily: "frying.pan.fill"
        case .minimal: "bolt.fill"
        }
    }
}

/// A treat someone chose. It sits outside the plan and never changes the day's numbers.
struct Treat: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var emoji: String
    var day: Int

    static let ideas: [(name: String, emoji: String)] = [
        ("Ice cream", "🍦"), ("Milkshake", "🥤"), ("Chocolate", "🍫"),
        ("Pizza", "🍕"), ("Burger", "🍔"), ("Doughnut", "🍩"),
        ("Film night", "🎬"), ("A lie-in", "😴"), ("Long bath", "🛁"),
    ]
}

/// One dish of the weekly cooking session.
struct BatchDish: Identifiable {
    var recipe: Recipe
    var servings: Double
    var days: [Int]
    var id: String { recipe.id }
    /// Cooked food keeps about 3 days in the fridge; the rest goes in the freezer.
    var fridgeBoxes: Int { days.filter { $0 - (days.first ?? 0) < 3 }.count }
    var freezerBoxes: Int { days.count - fridgeBoxes }
}

extension Recipe {
    var freezes: Bool { storage.contains("Freezer") }
    /// Has to be made the evening before.
    var nightBefore: Bool { steps.contains { $0.text.contains("overnight") } }
}
