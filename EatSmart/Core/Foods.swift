import Foundation

/// A food people can buy. Names, units and prices match the recipes, so the shopping list can merge them.
struct Food: Identifiable, Hashable {
    var name: String
    var emoji: String
    var aisle: Aisle
    /// One pack, in the unit recipes use.
    var pack: Double
    var unit: String
    /// Illustrative estimate in USD per unit. Not a store quote.
    var unitPrice: Double
    /// Edible grams in one unit: 1 for grams, the drained weight for a can.
    var grams: Double
    /// Grams in 100 g as sold, from USDA FoodData Central.
    var protein: Double
    var diets: [Diet]
    var allergens: [Allergen] = []
    /// How shop receipts write it.
    var words: [String]
    /// A receipt line with one of these is something else.
    var not: [String] = []

    var id: String { name }
    var price: Double { pack * unitPrice }
    var packProtein: Double { pack * grams * protein / 100 }
    var proteinPerDollar: Double { packProtein / max(price, 0.01) }
}

enum Foods {
    static let source = "Protein: USDA FoodData Central, for the food as sold (uncooked, or drained from the can). Brands differ, so check the label."

    private static let all: [Diet] = [.omnivore, .pescatarian, .vegetarian, .vegan]
    private static let veg: [Diet] = [.omnivore, .pescatarian, .vegetarian]
    private static let fish: [Diet] = [.omnivore, .pescatarian]
    private static let meat: [Diet] = [.omnivore]

    static let list: [Food] = [
        // Proteins
        Food(name: "Chicken breast", emoji: "🍗", aisle: .protein, pack: 450, unit: "g", unitPrice: 0.011, grams: 1, protein: 22.5, diets: meat,
             words: ["chicken breast", "chicken breasts", "chkn brst", "chkn breast", "chicken brst", "chk brst", "ckn brst", "chicken fillet", "chicken fillets"], not: ["nuggets", "breaded"]),
        Food(name: "Ground turkey", emoji: "🦃", aisle: .protein, pack: 450, unit: "g", unitPrice: 0.012, grams: 1, protein: 19.7, diets: meat,
             words: ["ground turkey", "grnd turkey", "gr turkey", "turkey mince", "grd turkey"]),
        Food(name: "Lean ground beef", emoji: "🥩", aisle: .protein, pack: 450, unit: "g", unitPrice: 0.015, grams: 1, protein: 20.0, diets: meat,
             words: ["ground beef", "grnd beef", "gr beef", "grd beef", "beef mince", "lean beef"]),
        Food(name: "Pork loin chops", emoji: "🍖", aisle: .protein, pack: 450, unit: "g", unitPrice: 0.010, grams: 1, protein: 21.6, diets: meat,
             words: ["pork loin", "pork chop", "pork chops", "prk chop", "prk chops"]),
        Food(name: "Salmon fillets", emoji: "🐟", aisle: .protein, pack: 300, unit: "g", unitPrice: 0.025, grams: 1, protein: 20.4, diets: fish, allergens: [.fish],
             words: ["salmon", "salmon fillet", "salmon fillets"], not: ["smoked", "canned", "cat"]),
        Food(name: "Cod fillets", emoji: "🐠", aisle: .protein, pack: 340, unit: "g", unitPrice: 0.018, grams: 1, protein: 17.8, diets: fish, allergens: [.fish],
             words: ["cod", "cod fillet", "cod fillets"], not: ["liver", "breaded"]),
        Food(name: "Shrimp", emoji: "🦐", aisle: .protein, pack: 340, unit: "g", unitPrice: 0.022, grams: 1, protein: 20.1, diets: fish, allergens: [.fish],
             words: ["shrimp", "prawns"], not: ["breaded"]),
        Food(name: "Canned tuna", emoji: "🥫", aisle: .protein, pack: 2, unit: "cans", unitPrice: 1.4, grams: 113, protein: 19.4, diets: fish, allergens: [.fish],
             words: ["tuna"], not: ["steak", "cat", "salad"]),
        Food(name: "Eggs", emoji: "🥚", aisle: .protein, pack: 12, unit: "", unitPrice: 0.30, grams: 50, protein: 12.6, diets: veg, allergens: [.eggs],
             words: ["eggs", "egg", "lrg eggs", "large eggs"], not: ["easter", "whites"]),
        Food(name: "Firm tofu", emoji: "🧊", aisle: .protein, pack: 400, unit: "g", unitPrice: 0.006, grams: 1, protein: 9.0, diets: all, allergens: [.soy],
             words: ["tofu", "firm tofu"]),
        Food(name: "Tempeh", emoji: "🌱", aisle: .protein, pack: 225, unit: "g", unitPrice: 0.014, grams: 1, protein: 20.3, diets: all, allergens: [.soy],
             words: ["tempeh"]),
        Food(name: "Edamame", emoji: "🫛", aisle: .protein, pack: 340, unit: "g", unitPrice: 0.008, grams: 1, protein: 11.9, diets: all, allergens: [.soy],
             words: ["edamame"]),
        Food(name: "Red lentils", emoji: "🍲", aisle: .protein, pack: 450, unit: "g", unitPrice: 0.004, grams: 1, protein: 23.9, diets: all,
             words: ["red lentils", "lentils", "lentil"]),
        Food(name: "Chickpeas", emoji: "🫘", aisle: .protein, pack: 1, unit: "cans", unitPrice: 1.0, grams: 250, protein: 7.05, diets: all,
             words: ["chickpeas", "chick peas", "garbanzo", "garbanzos", "garbanzo beans"]),
        Food(name: "Black beans", emoji: "🫘", aisle: .protein, pack: 1, unit: "cans", unitPrice: 1.0, grams: 250, protein: 6.03, diets: all,
             words: ["black beans", "blk beans", "black bean"]),
        // Dairy
        Food(name: "Greek yogurt", emoji: "🥣", aisle: .dairy, pack: 900, unit: "g", unitPrice: 0.006, grams: 1, protein: 10.2, diets: veg, allergens: [.dairy],
             words: ["greek yogurt", "grk yogurt", "greek yog", "grk ygrt", "greek yoghurt"]),
        Food(name: "Cottage cheese", emoji: "🥛", aisle: .dairy, pack: 450, unit: "g", unitPrice: 0.007, grams: 1, protein: 10.4, diets: veg, allergens: [.dairy],
             words: ["cottage cheese", "cottage chs", "cttg cheese", "cott cheese"]),
        Food(name: "Mozzarella", emoji: "🧀", aisle: .dairy, pack: 225, unit: "g", unitPrice: 0.013, grams: 1, protein: 24.3, diets: veg, allergens: [.dairy],
             words: ["mozzarella", "mozz"], not: ["sticks"]),
        Food(name: "Cheddar", emoji: "🧀", aisle: .dairy, pack: 225, unit: "g", unitPrice: 0.013, grams: 1, protein: 22.9, diets: veg, allergens: [.dairy],
             words: ["cheddar", "chedr", "cheddar cheese"]),
        Food(name: "Milk", emoji: "🥛", aisle: .dairy, pack: 1900, unit: "ml", unitPrice: 0.001, grams: 1.03, protein: 3.3, diets: veg, allergens: [.dairy],
             words: ["milk", "whole milk", "2 milk"], not: ["almond", "oat", "coconut", "rice", "condensed", "evaporated", "shake"]),
        // Carbohydrates
        Food(name: "Rolled oats", emoji: "🌾", aisle: .carbs, pack: 500, unit: "g", unitPrice: 0.004, grams: 1, protein: 13.2, diets: all, allergens: [.gluten],
             words: ["oats", "rolled oats", "oatmeal"], not: ["bar", "bars"]),
        Food(name: "Quinoa", emoji: "🍚", aisle: .carbs, pack: 350, unit: "g", unitPrice: 0.010, grams: 1, protein: 14.1, diets: all, words: ["quinoa"]),
        Food(name: "Rice", emoji: "🍚", aisle: .carbs, pack: 900, unit: "g", unitPrice: 0.003, grams: 1, protein: 7.13, diets: all,
             words: ["rice", "white rice", "brown rice", "basmati", "jasmine rice"], not: ["cakes", "krispies", "pudding"]),
        Food(name: "Pasta", emoji: "🍝", aisle: .carbs, pack: 450, unit: "g", unitPrice: 0.003, grams: 1, protein: 13.0, diets: all, allergens: [.gluten],
             words: ["pasta", "spaghetti", "penne", "fusilli", "macaroni"], not: ["salad"]),
        Food(name: "Wholegrain bread", emoji: "🍞", aisle: .carbs, pack: 16, unit: "slices", unitPrice: 0.20, grams: 40, protein: 12.4, diets: all, allergens: [.gluten],
             words: ["bread", "wholegrain bread", "whole wheat bread", "ww bread", "wheat bread"], not: ["banana", "garlic", "crumbs"]),
        Food(name: "Tortilla wraps", emoji: "🌯", aisle: .carbs, pack: 8, unit: "", unitPrice: 0.40, grams: 49, protein: 8.2, diets: all, allergens: [.gluten],
             words: ["tortillas", "tortilla", "wraps"], not: ["corn"]),
        Food(name: "Sweet potatoes", emoji: "🍠", aisle: .carbs, pack: 900, unit: "g", unitPrice: 0.003, grams: 1, protein: 1.57, diets: all,
             words: ["sweet potato", "sweet potatoes", "swt potato", "swt potatoes", "yams"], not: ["fries"]),
        Food(name: "Potatoes", emoji: "🥔", aisle: .carbs, pack: 1400, unit: "g", unitPrice: 0.002, grams: 1, protein: 2.05, diets: all,
             words: ["potatoes", "potato", "russet"], not: ["salad", "fries"]),
        // Vegetables and fruit
        Food(name: "Broccoli", emoji: "🥦", aisle: .produce, pack: 400, unit: "g", unitPrice: 0.005, grams: 1, protein: 2.82, diets: all, words: ["broccoli", "brocc", "broc"]),
        Food(name: "Spinach", emoji: "🥬", aisle: .produce, pack: 280, unit: "g", unitPrice: 0.012, grams: 1, protein: 2.86, diets: all, words: ["spinach", "baby spinach"], not: ["dip"]),
        Food(name: "Bell peppers", emoji: "🫑", aisle: .produce, pack: 3, unit: "", unitPrice: 1.0, grams: 119, protein: 0.99, diets: all,
             words: ["bell pepper", "bell peppers", "red pepper", "green pepper", "peppers"], not: ["flakes", "ground", "jalapeno"]),
        Food(name: "Carrots", emoji: "🥕", aisle: .produce, pack: 8, unit: "", unitPrice: 0.20, grams: 61, protein: 0.93, diets: all, words: ["carrots", "carrot"]),
        Food(name: "Onions", emoji: "🧅", aisle: .produce, pack: 3, unit: "", unitPrice: 0.6, grams: 110, protein: 1.1, diets: all,
             words: ["onions", "onion", "yellow onion", "yel onion"], not: ["rings", "powder", "green"]),
        Food(name: "Tomatoes", emoji: "🍅", aisle: .produce, pack: 4, unit: "", unitPrice: 0.5, grams: 123, protein: 0.88, diets: all,
             words: ["tomatoes", "tomato", "roma tomatoes"], not: ["paste", "canned", "chopped", "diced", "crushed", "ketchup"]),
        Food(name: "Bananas", emoji: "🍌", aisle: .produce, pack: 5, unit: "", unitPrice: 0.30, grams: 118, protein: 1.09, diets: all, words: ["bananas", "banana"], not: ["pudding", "bread", "muffin", "muffins", "split"]),
        Food(name: "Apples", emoji: "🍎", aisle: .produce, pack: 6, unit: "", unitPrice: 0.6, grams: 182, protein: 0.26, diets: all, words: ["apples", "apple"], not: ["pie", "cider"]),
        // Pantry
        Food(name: "Peanut butter", emoji: "🥜", aisle: .pantry, pack: 28, unit: "tbsp", unitPrice: 0.12, grams: 16, protein: 22.2, diets: all, allergens: [.nuts],
             words: ["peanut butter", "pnut butter", "peanut btr", "pnt butter"], not: ["cups"]),
        Food(name: "Almonds", emoji: "🌰", aisle: .pantry, pack: 225, unit: "g", unitPrice: 0.018, grams: 1, protein: 21.2, diets: all, allergens: [.nuts],
             words: ["almonds", "almond"], not: ["milk", "extract", "butter"]),
        Food(name: "Hummus", emoji: "🥣", aisle: .pantry, pack: 280, unit: "g", unitPrice: 0.008, grams: 1, protein: 7.78, diets: all, words: ["hummus", "houmous"]),
        Food(name: "Soy milk", emoji: "🥛", aisle: .pantry, pack: 1000, unit: "ml", unitPrice: 0.002, grams: 1.03, protein: 3.27, diets: all, allergens: [.soy],
             words: ["soy milk", "soymilk", "soya milk"]),
    ]

    private static let byName = Dictionary(uniqueKeysWithValues: list.map { ($0.name, $0) })
    static func named(_ name: String) -> Food? { byName[name] }
}

/// Finds known foods in the text of a shop receipt.
enum Receipt {
    struct Found: Identifiable, Equatable {
        var food: Food
        var packs: Int
        var id: String { food.id }
    }

    /// With one of these on the line it is a snack, a drink or pet food, not the food itself.
    private static let other: Set<String> = ["chocolate", "choc", "soup", "juice", "noodles", "noodle", "candy", "cookie", "cookies", "cake", "chips", "crackers",
                                             "flavored", "flavor", "sauce", "vinegar", "ice", "dog", "cat", "seasoning", "dressing", "coupon", "bag", "syrup"]

    static func foods(in lines: [String]) -> [Found] {
        var found: [Found] = []
        for line in lines {
            guard let food = food(in: line) else { continue }
            if let i = found.firstIndex(where: { $0.food == food }) { found[i].packs += 1 } else { found.append(Found(food: food, packs: 1)) }
        }
        return found
    }

    /// The longest name on the line wins, so "peanut butter" is never butter and "soy milk" is never milk.
    static func food(in line: String) -> Food? {
        let words = line.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        guard !words.isEmpty else { return nil }
        var best: (food: Food, length: Int)?
        for food in Foods.list where Set(food.not).isDisjoint(with: words) {
            for name in food.words {
                let parts = name.split(separator: " ").map(String.init)
                guard parts.count <= words.count, (0...(words.count - parts.count)).contains(where: { Array(words[$0..<$0 + parts.count]) == parts }) else { continue }
                guard other.subtracting(parts).isDisjoint(with: words) else { continue }
                if name.count > best?.length ?? 0 { best = (food, name.count) }
            }
        }
        return best?.food
    }
}
