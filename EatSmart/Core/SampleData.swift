import Foundation

/// The recipes that come with the app. The server can correct them and add more, see RecipeLibrary.
/// Prices are illustrative US estimates, not supermarket quotes.
enum SampleData {
    static let pricesNote = "Illustrative US average estimates · not store quotes · updated Dec 2026"

    private static let all: [Diet] = [.omnivore, .pescatarian, .vegetarian, .vegan]
    private static let veg: [Diet] = [.omnivore, .pescatarian, .vegetarian]
    private static let fish: [Diet] = [.omnivore, .pescatarian]
    private static let meat: [Diet] = [.omnivore]

    private static func i(_ n: String, _ q: Double, _ u: String, _ a: Aisle, _ p: Double) -> Ingredient {
        Ingredient(name: n, qty: q, unit: u, aisle: a, unitPrice: p)
    }
    private static func s(_ a: CookAction, _ t: String, _ sec: Int? = nil) -> RecipeStep { RecipeStep(text: t, seconds: sec, action: a) }

    // Shared ingredients keep names and units identical so the shopping list can merge them.
    private static func oats(_ q: Double) -> Ingredient { i("Rolled oats", q, "g", .carbs, 0.004) }
    private static func rice(_ q: Double) -> Ingredient { i("Rice", q, "g", .carbs, 0.003) }
    private static func eggs(_ q: Double) -> Ingredient { i("Eggs", q, "", .protein, 0.30) }
    private static func chicken(_ q: Double) -> Ingredient { i("Chicken breast", q, "g", .protein, 0.011) }
    private static func turkey(_ q: Double) -> Ingredient { i("Ground turkey", q, "g", .protein, 0.012) }
    private static func tofu(_ q: Double) -> Ingredient { i("Firm tofu", q, "g", .protein, 0.006) }
    private static func yogurt(_ q: Double) -> Ingredient { i("Greek yogurt", q, "g", .dairy, 0.006) }
    private static func banana(_ q: Double) -> Ingredient { i("Bananas", q, "", .produce, 0.30) }
    private static func broccoli(_ q: Double) -> Ingredient { i("Broccoli", q, "g", .produce, 0.005) }
    private static func spinach(_ q: Double) -> Ingredient { i("Spinach", q, "g", .produce, 0.012) }
    private static func pepper(_ q: Double) -> Ingredient { i("Bell peppers", q, "", .produce, 1.0) }
    private static func onion(_ q: Double) -> Ingredient { i("Onions", q, "", .produce, 0.6) }
    private static func oil(_ q: Double) -> Ingredient { i("Olive oil", q, "tbsp", .pantry, 0.15) }
    private static func pb(_ q: Double) -> Ingredient { i("Peanut butter", q, "tbsp", .pantry, 0.12) }
    private static func bread(_ q: Double) -> Ingredient { i("Wholegrain bread", q, "slices", .carbs, 0.20) }
    private static func beans(_ q: Double) -> Ingredient { i("Black beans", q, "cans", .protein, 1.0) }
    private static func chickpeas(_ q: Double) -> Ingredient { i("Chickpeas", q, "cans", .protein, 1.0) }
    private static func tomatoes(_ q: Double) -> Ingredient { i("Chopped tomatoes", q, "cans", .pantry, 0.9) }
    private static func soy(_ q: Double) -> Ingredient { i("Soy sauce", q, "tbsp", .pantry, 0.10) }
    private static func berries(_ q: Double) -> Ingredient { i("Frozen berries", q, "g", .produce, 0.010) }
    private static func carrots(_ q: Double) -> Ingredient { i("Carrots", q, "", .produce, 0.20) }

    static let fridge = "Cool within 2 hours. Fridge: up to 3 days in a sealed container."
    static let freezer = "Cool within 2 hours. Fridge: 3 days. Freezer: up to 3 months."
    static let hot = "Reheat until steaming hot all the way through. Reheat only once."

    static let builtIn: [Recipe] = [
        Recipe(id: "protein-oats", title: "Creamy Protein Oats", blurb: "Warm oats with yogurt and banana. Five minutes, one pot.", emoji: "🥣", meal: .breakfast, servings: 1, prep: 2, cook: 5, difficulty: .beginner, kcal: 430, protein: 26, carbs: 62, fat: 8, fiber: 8,
               ingredients: [oats(70), yogurt(150), banana(1), i("Milk", 200, "ml", .dairy, 0.001)],
               steps: [s(.combinePot, "Put the oats and milk in a small pot."), s(.stir, "Cook on medium heat, stirring, until thick.", 240), s(.stirIn, "Take off the heat and stir in the yogurt."), s(.chopBanana, "Slice the banana on top and eat warm.")],
               storage: "Best eaten fresh.", reheat: "Add a splash of milk and warm gently.", allergens: [.gluten, .dairy], diets: veg, needs: [.stove]),
        Recipe(id: "eggs-toast", title: "Soft Scrambled Eggs on Toast", blurb: "Three eggs, two slices of toast, a handful of spinach.", emoji: "🍳", meal: .breakfast, servings: 1, prep: 3, cook: 5, difficulty: .beginner, kcal: 420, protein: 27, carbs: 28, fat: 22, fiber: 5,
               ingredients: [eggs(3), bread(2), spinach(40), oil(0.5)],
               steps: [s(.whisk, "Crack the eggs into a bowl and beat with a fork."), s(.heat, "Warm the oil in a pan on low heat."), s(.scramble, "Pour in the eggs and stir slowly until just set.", 120), s(.stir, "Stir in the spinach until it wilts.", 30), s(.toast, "Toast the bread and pile the eggs on top.")],
               storage: "Best eaten fresh.", reheat: "Not recommended.", allergens: [.eggs, .gluten], diets: veg, needs: [.stove]),
        Recipe(id: "yogurt-bowl", title: "Greek Yogurt Berry Bowl", blurb: "No cooking. High protein, ready in two minutes.", emoji: "🫐", meal: .breakfast, servings: 1, prep: 3, cook: 0, difficulty: .beginner, kcal: 360, protein: 28, carbs: 46, fat: 6, fiber: 6,
               ingredients: [yogurt(250), berries(100), oats(30), i("Honey", 1, "tbsp", .pantry, 0.20)],
               steps: [s(.spoon, "Spoon the yogurt into a bowl."), s(.top, "Top with the berries and oats."), s(.drizzle, "Drizzle with honey.")],
               storage: "Keeps 1 day in the fridge without the oats.", reheat: "Eat cold.", allergens: [.dairy, .gluten], diets: veg, needs: []),
        Recipe(id: "tofu-scramble", title: "Golden Tofu Scramble", blurb: "A plant-based scramble with peppers and spinach.", emoji: "🌱", meal: .breakfast, servings: 2, prep: 5, cook: 8, difficulty: .beginner, kcal: 340, protein: 24, carbs: 26, fat: 16, fiber: 6,
               ingredients: [tofu(300), pepper(1), spinach(60), bread(2), oil(1)],
               steps: [s(.crumble, "Crumble the tofu with your hands into small pieces."), s(.chopVegetables, "Dice the pepper."), s(.fryVegetables, "Fry the pepper in the oil until soft.", 180), s(.fryTofu, "Add the tofu and cook until golden.", 240), s(.stirIn, "Stir in the spinach and serve with toast.")],
               storage: fridge, reheat: hot, allergens: [.soy, .gluten], diets: all, needs: [.stove]),
        Recipe(id: "pb-overnight-oats", title: "Peanut Butter Overnight Oats", blurb: "Mix it tonight, eat it tomorrow. No cooking.", emoji: "🥜", meal: .breakfast, servings: 1, prep: 5, cook: 0, difficulty: .beginner, kcal: 470, protein: 18, carbs: 64, fat: 17, fiber: 10,
               ingredients: [oats(70), pb(1.5), banana(1), i("Soy milk", 200, "ml", .pantry, 0.002)],
               steps: [s(.combineJar, "Put the oats, milk and peanut butter in a jar."), s(.chill, "Stir well, close the lid and chill overnight."), s(.chopBanana, "Slice the banana on top before eating.")],
               storage: "Fridge: up to 2 days.", reheat: "Eat cold.", allergens: [.nuts, .gluten, .soy], diets: all, needs: []),

        Recipe(id: "chicken-rice", title: "Chicken & Rice Bowl", blurb: "The classic. Juicy chicken, fluffy rice, green veg.", emoji: "🍗", meal: .lunch, servings: 2, prep: 10, cook: 20, difficulty: .beginner, kcal: 560, protein: 46, carbs: 62, fat: 12, fiber: 5,
               ingredients: [chicken(350), rice(150), broccoli(250), oil(1), soy(1)],
               steps: [s(.simmer, "Rinse the rice, then simmer it in twice its volume of water with the lid on.", 720), s(.chopChicken, "Cut the chicken into bite-size pieces."), s(.fryMeat, "Fry the chicken in the oil until golden and no longer pink inside.", 420), s(.steam, "Steam or boil the broccoli until bright green.", 240), s(.serveChicken, "Divide into bowls and splash with soy sauce.")],
               storage: freezer, reheat: hot, allergens: [.gluten, .soy], diets: meat, needs: [.stove]),
        Recipe(id: "tuna-wraps", title: "Tuna Crunch Wraps", blurb: "No cooking. Mix, wrap, eat.", emoji: "🌯", meal: .lunch, servings: 2, prep: 8, cook: 0, difficulty: .beginner, kcal: 450, protein: 36, carbs: 42, fat: 14, fiber: 6,
               ingredients: [i("Canned tuna", 2, "cans", .protein, 1.40), i("Tortilla wraps", 2, "", .carbs, 0.40), yogurt(60), carrots(1), spinach(40)],
               steps: [s(.drain, "Drain the tuna and tip it into a bowl."), s(.grate, "Grate the carrot and add it with the yogurt. Mix."), s(.wrap, "Lay spinach on each wrap, spoon on the tuna and roll up tightly.")],
               storage: "Keep the filling in the fridge for up to 2 days. Wrap just before eating.", reheat: "Eat cold.", allergens: [.fish, .gluten, .dairy], diets: fish, needs: []),
        Recipe(id: "bean-burrito-bowl", title: "Black Bean Burrito Bowl", blurb: "Cheap, filling and fully plant-based.", emoji: "🌮", meal: .lunch, servings: 2, prep: 8, cook: 15, difficulty: .beginner, kcal: 520, protein: 20, carbs: 88, fat: 9, fiber: 18,
               ingredients: [beans(1), rice(150), pepper(1), onion(0.5), tomatoes(0.5), oil(1)],
               steps: [s(.simmer, "Simmer the rice in twice its volume of water with the lid on.", 720), s(.diceOnion, "Dice the onion and pepper."), s(.fryVegetables, "Fry them in the oil until soft.", 300), s(.simmerSauce, "Add the drained beans and tomatoes and simmer.", 300), s(.serveRice, "Serve the beans over the rice.")],
               storage: freezer, reheat: hot, allergens: [], diets: all, needs: [.stove]),
        Recipe(id: "turkey-pasta", title: "Turkey Tomato Pasta", blurb: "A lighter bolognese that reheats well.", emoji: "🍝", meal: .lunch, servings: 3, prep: 8, cook: 20, difficulty: .beginner, kcal: 590, protein: 40, carbs: 70, fat: 14, fiber: 7,
               ingredients: [turkey(400), i("Pasta", 250, "g", .carbs, 0.003), tomatoes(1), onion(1), oil(1)],
               steps: [s(.boil, "Boil the pasta in salted water until just tender, then drain.", 600), s(.diceOnion, "Dice the onion."), s(.addOnions, "Fry it in the oil until soft.", 180), s(.fryMince, "Add the turkey and break it up until browned all over.", 360), s(.simmerSauce, "Pour in the tomatoes and simmer.", 420), s(.tossPasta, "Stir the pasta through the sauce.")],
               storage: freezer, reheat: hot, allergens: [.gluten], diets: meat, needs: [.stove]),
        Recipe(id: "chickpea-salad", title: "Smashed Chickpea Salad", blurb: "No cooking. Great in a sandwich or on its own.", emoji: "🥗", meal: .lunch, servings: 2, prep: 10, cook: 0, difficulty: .beginner, kcal: 430, protein: 18, carbs: 58, fat: 13, fiber: 14,
               ingredients: [chickpeas(1), bread(4), carrots(1), spinach(40), oil(1)],
               steps: [s(.mash, "Drain the chickpeas and mash them roughly with a fork."), s(.grate, "Grate the carrot and mix it in with the oil and a pinch of salt."), s(.serveSandwich, "Serve on bread with spinach.")],
               storage: "Fridge: up to 3 days in a sealed container.", reheat: "Eat cold.", allergens: [.gluten], diets: all, needs: []),

        Recipe(id: "salmon-traybake", title: "Salmon & Sweet Potato Traybake", blurb: "One tray, almost no washing up.", emoji: "🐟", meal: .dinner, servings: 2, prep: 10, cook: 25, difficulty: .intermediate, kcal: 610, protein: 38, carbs: 48, fat: 28, fiber: 8,
               ingredients: [i("Salmon fillets", 300, "g", .protein, 0.025), i("Sweet potatoes", 500, "g", .carbs, 0.003), broccoli(250), oil(1)],
               steps: [s(.preheat, "Heat the oven to 200°C / 400°F."), s(.roastVegetables, "Cut the sweet potato into small cubes, toss in the oil and roast.", 900), s(.roastSalmon, "Add the salmon and broccoli to the tray and roast until the salmon flakes easily.", 720), s(.serveTray, "Serve straight from the tray.")],
               storage: "Fridge: up to 2 days.", reheat: hot, allergens: [.fish], diets: fish, needs: [.oven]),
        Recipe(id: "turkey-chili", title: "Big-Batch Turkey Chili", blurb: "Cook once, eat four times.", emoji: "🌶️", meal: .dinner, servings: 4, prep: 10, cook: 30, difficulty: .beginner, kcal: 520, protein: 42, carbs: 54, fat: 13, fiber: 12,
               ingredients: [turkey(500), beans(1), tomatoes(2), onion(1), pepper(1), rice(200), oil(1)],
               steps: [s(.diceOnion, "Dice the onion and pepper."), s(.fryVegetables, "Fry them in the oil until soft.", 300), s(.fryMince, "Add the turkey and cook until browned all over.", 360), s(.simmerSauce, "Add the tomatoes and drained beans and simmer gently.", 1200), s(.cookRice, "Meanwhile simmer the rice in twice its volume of water.", 720), s(.serveRice, "Serve the chili over the rice.")],
               storage: freezer, reheat: hot, allergens: [], diets: meat, needs: [.stove]),
        Recipe(id: "lentil-curry", title: "Red Lentil Coconut Curry", blurb: "Comforting, cheap and plant-based.", emoji: "🍛", meal: .dinner, servings: 3, prep: 8, cook: 25, difficulty: .beginner, kcal: 540, protein: 22, carbs: 82, fat: 13, fiber: 14,
               ingredients: [i("Red lentils", 250, "g", .protein, 0.004), tomatoes(1), onion(1), spinach(80), rice(200), i("Coconut milk", 0.5, "cans", .pantry, 1.6), i("Curry powder", 1, "tbsp", .pantry, 0.25)],
               steps: [s(.diceOnion, "Dice the onion."), s(.softenOnions, "Soften it in a pot with a splash of water.", 240), s(.stir, "Stir in the curry powder, lentils, tomatoes, coconut milk and two cups of water."), s(.simmerSauce, "Simmer until the lentils are soft, stirring now and then.", 1080), s(.cookRice, "Meanwhile simmer the rice in twice its volume of water.", 720), s(.stirIn, "Stir in the spinach and serve over rice.")],
               storage: freezer, reheat: hot, allergens: [], diets: all, needs: [.stove]),
        Recipe(id: "chicken-stirfry", title: "Chicken Veg Stir-Fry", blurb: "Fast, colourful and high in protein.", emoji: "🥡", meal: .dinner, servings: 2, prep: 10, cook: 12, difficulty: .beginner, kcal: 540, protein: 44, carbs: 60, fat: 12, fiber: 6,
               ingredients: [chicken(350), pepper(1), broccoli(200), carrots(1), rice(150), soy(2), oil(1)],
               steps: [s(.simmer, "Simmer the rice in twice its volume of water with the lid on.", 720), s(.chopChicken, "Slice the chicken and vegetables thinly."), s(.fryMeat, "Fry the chicken in the oil on high heat until cooked through.", 300), s(.stirFry, "Add the vegetables and stir-fry until just tender.", 240), s(.serveChicken, "Add the soy sauce and serve over rice.")],
               storage: "Fridge: up to 3 days.", reheat: hot, allergens: [.gluten, .soy], diets: meat, needs: [.stove]),
        Recipe(id: "tofu-stirfry", title: "Crispy Tofu Stir-Fry", blurb: "Golden tofu with crunchy vegetables.", emoji: "🥦", meal: .dinner, servings: 2, prep: 10, cook: 15, difficulty: .beginner, kcal: 510, protein: 26, carbs: 66, fat: 16, fiber: 8,
               ingredients: [tofu(400), pepper(1), broccoli(200), carrots(1), rice(150), soy(2), oil(1)],
               steps: [s(.simmer, "Simmer the rice in twice its volume of water with the lid on.", 720), s(.chopTofu, "Pat the tofu dry and cut it into cubes."), s(.fryTofu, "Fry the tofu in the oil until golden on all sides.", 420), s(.stirFry, "Add the sliced vegetables and stir-fry until just tender.", 240), s(.serveTofu, "Add the soy sauce and serve over rice.")],
               storage: "Fridge: up to 3 days.", reheat: hot, allergens: [.gluten, .soy], diets: all, needs: [.stove]),

        Recipe(id: "cottage-fruit", title: "Cottage Cheese & Fruit", blurb: "A two-minute protein snack.", emoji: "🍌", meal: .snack, servings: 1, prep: 2, cook: 0, difficulty: .beginner, kcal: 220, protein: 22, carbs: 28, fat: 3, fiber: 3,
               ingredients: [i("Cottage cheese", 180, "g", .dairy, 0.007), banana(1)],
               steps: [s(.spoon, "Spoon the cottage cheese into a bowl."), s(.chopBanana, "Slice the banana on top.")],
               storage: "Best eaten fresh.", reheat: "Eat cold.", allergens: [.dairy], diets: veg, needs: []),
        Recipe(id: "pb-toast", title: "Peanut Butter Banana Toast", blurb: "Sweet, quick energy before training.", emoji: "🍞", meal: .snack, servings: 1, prep: 3, cook: 2, difficulty: .beginner, kcal: 290, protein: 10, carbs: 40, fat: 11, fiber: 6,
               ingredients: [bread(1), pb(1), banana(1)],
               steps: [s(.toast, "Toast the bread."), s(.spread, "Spread with peanut butter and top with sliced banana.")],
               storage: "Best eaten fresh.", reheat: "Not needed.", allergens: [.nuts, .gluten], diets: all, needs: []),
        Recipe(id: "hummus-carrots", title: "Carrot Sticks & Hummus", blurb: "Sprout's favourite. Crunchy and filling.", emoji: "🥕", meal: .snack, servings: 1, prep: 4, cook: 0, difficulty: .beginner, kcal: 210, protein: 7, carbs: 24, fat: 10, fiber: 8,
               ingredients: [carrots(3), i("Hummus", 80, "g", .pantry, 0.008)],
               steps: [s(.peel, "Peel the carrots and cut them into sticks."), s(.serveDip, "Serve with the hummus for dipping.")],
               storage: "Cut carrots keep 3 days in water in the fridge.", reheat: "Eat cold.", allergens: [], diets: all, needs: []),
    ]
}
