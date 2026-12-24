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
        case .muscle: "Extra calories to suit your body, with plenty of protein."
        case .fatLoss: "Fewer calories to suit your body, with protein to protect muscle."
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
    /// For finding stores. Only Apple Maps gets it.
    var zip: String?
    var shop: GroceryStore?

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

/// What your hands do in a step. Each has an animation, Cooking/cook-<name>.json, drawn by CookAnimations/make.py.
enum CookAction: String, Codable, CaseIterable {
    case combinePot = "combine-pot"
    case combineJar = "combine-jar"
    case spoon
    case top
    case drizzle
    case chopVegetables = "chop-vegetables"
    case chopBanana = "chop-banana"
    case chopChicken = "chop-chicken"
    case chopTofu = "chop-tofu"
    case peel
    case grate
    case crumble
    case mash
    case whisk
    case drain
    case heat
    case fryVegetables = "fry-vegetables"
    case fryMeat = "fry-meat"
    case fryMince = "fry-mince"
    case fryTofu = "fry-tofu"
    case stirFry = "stir-fry"
    case scramble
    case stir
    case stirIn = "stir-in"
    case simmer
    case simmerSauce = "simmer-sauce"
    case boil
    case steam
    case preheat
    case roastVegetables = "roast-vegetables"
    case roastSalmon = "roast-salmon"
    case toast
    case spread
    case wrap
    case chill
    case serveRice = "serve-rice"
    case serveChicken = "serve-chicken"
    case serveTofu = "serve-tofu"
    case serveTray = "serve-tray"
    case serveSandwich = "serve-sandwich"
    case serveDip = "serve-dip"
    case cook
    // The rest of the library: CookAnimations/LIBRARY.md says which action each one shows.
    case peelOnion = "peel-onion"
    case halveOnion = "halve-onion"
    case sliceOnion = "slice-onion"
    case diceOnion = "dice-onion"
    case minceOnion = "mince-onion"
    case chopGreenOnion = "chop-green-onion"
    case washTomatoes = "wash-tomatoes"
    case removeStem = "remove-stem"
    case halveTomato = "halve-tomato"
    case diceTomato = "dice-tomato"
    case sliceTomato = "slice-tomato"
    case crushTomato = "crush-tomato"
    case separateCloves = "separate-cloves"
    case peelGarlic = "peel-garlic"
    case crushGarlic = "crush-garlic"
    case minceGarlic = "mince-garlic"
    case sliceGarlic = "slice-garlic"
    case washVegetables = "wash-vegetables"
    case sliceCarrots = "slice-carrots"
    case diceCarrots = "dice-carrots"
    case julienne
    case rinseFruit = "rinse-fruit"
    case drainVegetables = "drain-vegetables"
    case washRice = "wash-rice"
    case cleanMushrooms = "clean-mushrooms"
    case scrubPotatoes = "scrub-potatoes"
    case patDry = "pat-dry"
    case cleanSeafood = "clean-seafood"
    case trim
    case drainCan = "drain-can"
    case roughChop = "rough-chop"
    case fineChop = "fine-chop"
    case dice
    case smallDice = "small-dice"
    case largeDice = "large-dice"
    case slice
    case thinSlice = "thin-slice"
    case brunoise
    case chopHerbs = "chop-herbs"
    case cutStrips = "cut-strips"
    case cutWedges = "cut-wedges"
    case cutRounds = "cut-rounds"
    case measureFlour = "measure-flour"
    case measureSugar = "measure-sugar"
    case measureLiquid = "measure-liquid"
    case measureOil = "measure-oil"
    case measureSpices = "measure-spices"
    case weigh
    case levelCup = "level-cup"
    case crackEggs = "crack-eggs"
    case separateEggs = "separate-eggs"
    case beatButter = "beat-butter"
    case fold
    case mixBatter = "mix-batter"
    case combineDry = "combine-dry"
    case combineWet = "combine-wet"
    case kneadDough = "knead-dough"
    case creamButterSugar = "cream-butter-sugar"
    case blend
    case emulsify
    case tossSalad = "toss-salad"
    case addSalt = "add-salt"
    case addPepper = "add-pepper"
    case sprinkleSpices = "sprinkle-spices"
    case addHerbs = "add-herbs"
    case pourSeasoning = "pour-seasoning"
    case rubSpices = "rub-spices"
    case coat
    case marinateChicken = "marinate-chicken"
    case marinateFish = "marinate-fish"
    case tasteSeason = "taste-season"
    case addOnions = "add-onions"
    case softenOnions = "soften-onions"
    case sauteGarlic = "saute-garlic"
    case shallowFry = "shallow-fry"
    case deepFry = "deep-fry"
    case panFry = "pan-fry"
    case brownMeat = "brown-meat"
    case flip
    case removeFromOil = "remove-from-oil"
    case drainOil = "drain-oil"
    case boilWater = "boil-water"
    case boilIngredients = "boil-ingredients"
    case lowHeat = "low-heat"
    case mediumHeat = "medium-heat"
    case highHeat = "high-heat"
    case reduceSauce = "reduce-sauce"
    case stirOccasionally = "stir-occasionally"
    case coverPot = "cover-pot"
    case removeLid = "remove-lid"
    case drainCooked = "drain-cooked"
    case greasePan = "grease-pan"
    case lineTray = "line-tray"
    case pourBatter = "pour-batter"
    case trayIn = "tray-in"
    case bake
    case broil
    case rotateTray = "rotate-tray"
    case checkDoneness = "check-doneness"
    case removeTray = "remove-tray"
    case cool
    case meltChocolate = "melt-chocolate"
    case meltButter = "melt-butter"
    case toastSpices = "toast-spices"
    case caramelizeOnions = "caramelize-onions"
    case blanch
    case iceBath = "ice-bath"
    case deglaze
    case braise
    case poachEggs = "poach-eggs"
    case flambe
    case temperChocolate = "temper-chocolate"
    case smoke
    case pourStock = "pour-stock"
    case addCream = "add-cream"
    case addTomatoSauce = "add-tomato-sauce"
    case whiskSauce = "whisk-sauce"
    case thickenSauce = "thicken-sauce"
    case blendSauce = "blend-sauce"
    case strainSauce = "strain-sauce"
    case pourSauce = "pour-sauce"
    case drizzleDressing = "drizzle-dressing"
    case siftFlour = "sift-flour"
    case activateYeast = "activate-yeast"
    case rollDough = "roll-dough"
    case stretchDough = "stretch-dough"
    case foldDough = "fold-dough"
    case cutDough = "cut-dough"
    case shapeBread = "shape-bread"
    case proofDough = "proof-dough"
    case eggWash = "egg-wash"
    case pipeCream = "pipe-cream"
    case decoratePastry = "decorate-pastry"
    case measureRiceWater = "measure-rice-water"
    case toastRice = "toast-rice"
    case addRice = "add-rice"
    case cookRice = "cook-rice"
    case fluffRice = "fluff-rice"
    case stirPasta = "stir-pasta"
    case drainPasta = "drain-pasta"
    case tossPasta = "toss-pasta"
    case cookCouscous = "cook-couscous"
    case cookQuinoa = "cook-quinoa"
    case plateFood = "plate-food"
    case garnish
    case sprinkleHerbs = "sprinkle-herbs"
    case lemonWedge = "lemon-wedge"
    case drizzleOil = "drizzle-oil"
    case finalSeasoning = "final-seasoning"
    case wipePlate = "wipe-plate"
    case sliceDish = "slice-dish"
    case washHands = "wash-hands"
    case putOnGloves = "put-on-gloves"
    case sanitizeCounter = "sanitize-counter"
    case cleanKnife = "clean-knife"
    case cleanBoard = "clean-board"
    case separateRaw = "separate-raw"
    case storeLeftovers = "store-leftovers"
    case refrigerate
    case checkTemperature = "check-temperature"
    case foodWaste = "food-waste"
}

struct RecipeStep: Codable, Hashable {
    var text: String
    var seconds: Int?
    /// Picks the animation. A step without one shows the general `cook` animation.
    var action: CookAction?
}

extension RecipeStep {
    /// A recipe from the server may name an animation this version doesn't have yet.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        text = try c.decode(String.self, forKey: .text)
        seconds = try c.decodeIfPresent(Int.self, forKey: .seconds)
        action = try c.decodeIfPresent(String.self, forKey: .action).flatMap(CookAction.init)
    }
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

    /// The app divides by some of these numbers, so a recipe from outside is checked first.
    var isSound: Bool {
        !id.isEmpty && !title.isEmpty && (1...50).contains(servings) && (1...3000).contains(kcal)
            && [prep, cook, protein, carbs, fat, fiber].allSatisfy { (0...1000).contains($0) }
            && !ingredients.isEmpty && Set(ingredients.map(\.id)).count == ingredients.count
            && ingredients.allSatisfy { !$0.name.isEmpty && $0.qty > 0 && $0.qty < 100_000 && $0.unitPrice >= 0 && $0.unitPrice < 1000 }
            && !steps.isEmpty && steps.allSatisfy { !$0.text.isEmpty && (1...86_400).contains($0.seconds ?? 1) }
            && !diets.isEmpty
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
    /// The person added it themselves, on top of what recipes need.
    var own = false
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
