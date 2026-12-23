import Foundation

protocol Choice: CaseIterable, Identifiable, Hashable, Codable, RawRepresentable where RawValue == String {
    var label: String { get }
}
extension Choice {
    var id: String { rawValue }
}

enum Sex: String, Choice {
    case male, female
    var label: String { self == .male ? "Male" : "Female" }
}

enum Goal: String, Choice {
    case muscle, fatLoss, recomp, performance
    var label: String {
        switch self {
        case .muscle: "Gain weight and muscle"
        case .fatLoss: "Lose weight"
        case .recomp: "Recomposition"
        case .performance: "Performance"
        }
    }
    var detail: String {
        switch self {
        case .muscle: "A small calorie surplus with plenty of protein."
        case .fatLoss: "A moderate deficit that protects muscle."
        case .recomp: "Maintenance calories, high protein."
        case .performance: "Enough fuel to train hard and recover."
        }
    }
    var symbol: String {
        switch self {
        case .muscle: "dumbbell.fill"
        case .fatLoss: "flame.fill"
        case .recomp: "arrow.triangle.2.circlepath"
        case .performance: "bolt.fill"
        }
    }
}

enum Activity: String, Choice {
    case sedentary, light, moderate, active
    var label: String {
        switch self {
        case .sedentary: "Mostly sitting"
        case .light: "Lightly active"
        case .moderate: "On my feet a lot"
        case .active: "Physical job"
        }
    }
    var multiplier: Double {
        switch self {
        case .sedentary: 1.2
        case .light: 1.35
        case .moderate: 1.5
        case .active: 1.65
        }
    }
}

enum Diet: String, Choice {
    case omnivore, pescatarian, vegetarian, vegan
    var label: String { rawValue.capitalized }
}

enum Skill: String, Choice {
    case beginner, intermediate, advanced
    var label: String { rawValue.capitalized }
}

enum Allergen: String, Choice {
    case gluten, dairy, eggs, fish, nuts, soy
    var label: String { rawValue.capitalized }
}

enum Equipment: String, Choice {
    case stove, oven, microwave, airFryer, blender
    var label: String { self == .airFryer ? "Air fryer" : rawValue.capitalized }
}

enum MealType: String, Choice {
    case breakfast, lunch, dinner, snack
    var label: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .breakfast: "sunrise.fill"
        case .lunch: "sun.max.fill"
        case .dinner: "moon.stars.fill"
        case .snack: "carrot.fill"
        }
    }
}

enum Aisle: String, Choice {
    case protein, carbs, produce, dairy, pantry
    var label: String {
        switch self {
        case .protein: "Proteins"
        case .carbs: "Carbohydrates"
        case .produce: "Vegetables & fruit"
        case .dairy: "Dairy"
        case .pantry: "Pantry"
        }
    }
}

struct Profile: Codable, Equatable {
    var name = ""
    var age = 25
    var sex: Sex = .male
    var heightCm = 175.0
    var weightKg = 75.0
    var goal: Goal = .muscle
    var targetWeightKg = 78.0
    var trainingDays = 3
    var activity: Activity = .light
    var diet: Diet = .omnivore
    var allergies: Set<Allergen> = []
    var dislikes = ""
    var skill: Skill = .beginner
    var equipment: Set<Equipment> = [.stove, .microwave]
    var weeklyBudget = 65.0
    var mealsPerDay = 3
    // Optional, so profiles saved by older versions still load.
    var persona: Persona?
    var cookStyle: CookStyle?
    /// Which personal numbers were typed in by the person, not left at a starting value.
    var entered: Set<String>?
    /// Nil follows the phone's region.
    var units: Units?

    var unit: Units { units ?? .local }

    var style: CookStyle { cookStyle ?? .daily }
    var showsMacros: Bool { persona?.showsMacros ?? true }
}

struct Targets: Codable, Equatable {
    var bmr = 0
    var tdee = 0
    var calories = 0
    var protein = 0
    var carbs = 0
    var fat = 0
    var weeksToGoal: Int?
    var notes: [String] = []
}

struct Ingredient: Codable, Hashable, Identifiable {
    var name: String
    var qty: Double
    var unit: String
    var aisle: Aisle
    /// Illustrative estimate in USD per unit. Not a store quote.
    var unitPrice: Double
    var id: String { name + "|" + unit }
}

struct RecipeStep: Codable, Hashable {
    var text: String
    var seconds: Int?
}

struct Recipe: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var blurb: String
    var emoji: String
    var meal: MealType
    var servings: Int
    var prep: Int
    var cook: Int
    var difficulty: Skill
    // Per serving
    var kcal: Int
    var protein: Int
    var carbs: Int
    var fat: Int
    var fiber: Int
    var ingredients: [Ingredient]
    var steps: [RecipeStep]
    var storage: String
    var reheat: String
    var allergens: [Allergen]
    var diets: [Diet]
    var needs: [Equipment]

    var totalTime: Int { prep + cook }
    var costPerServing: Double {
        ingredients.reduce(0) { $0 + $1.qty * $1.unitPrice } / Double(max(servings, 1))
    }
}

struct PlannedMeal: Codable, Identifiable, Hashable {
    var id = UUID()
    var recipeID: String
    var meal: MealType
    var servings: Double
    var done = false
    /// Set when they had something else instead of the suggestion.
    var own: OwnMeal?
    /// A snack added on top of the plan.
    var extra: Bool?
    /// Its ingredients left the shopping list when something else was eaten.
    var offList: Bool?
}

struct PlanDay: Codable, Identifiable, Hashable {
    var id: Int
    var date: Date
    var meals: [PlannedMeal]
}

struct ShoppingItem: Identifiable, Hashable {
    var name: String
    var qty: Double
    var unit: String
    var aisle: Aisle
    var cost: Double
    /// The recipes that need it.
    var recipes: [String] = []
    var id: String { name + "|" + unit }
}

/// A recipe someone wants to cook, and for how many servings.
struct ChosenRecipe: Codable, Identifiable, Hashable {
    var id: String
    var servings: Double
}

struct PantryItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var qty: Double
    var unit: String
}

struct WeightEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
    var kg: Double
}

struct Macros: Equatable {
    var kcal = 0.0
    var protein = 0.0
    var carbs = 0.0
    var fat = 0.0
    static func + (a: Macros, b: Macros) -> Macros {
        Macros(kcal: a.kcal + b.kcal, protein: a.protein + b.protein, carbs: a.carbs + b.carbs, fat: a.fat + b.fat)
    }
}

extension Double {
    var money: String { String(format: "$%.2f", self) }
    var clean: String {
        if self == rounded() { return String(Int(self)) }
        let two = String(format: "%.2f", self)
        return two.hasSuffix("0") ? String(two.dropLast()) : two
    }
}
