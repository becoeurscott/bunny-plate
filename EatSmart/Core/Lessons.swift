import Foundation

struct Source: Hashable {
    var name: String
    var url: String
}

struct LessonPart: Hashable {
    var title: String
    var text: String
}

struct Lesson: Identifiable, Hashable {
    enum Shelf: String, CaseIterable {
        case basics, goals, supplements
        var title: String {
            switch self {
            case .basics: "Food basics"
            case .goals: "Reaching your goal"
            case .supplements: "Supplements, honestly"
            }
        }
    }
    var id: String
    var shelf: Shelf
    var emoji: String
    var title: String
    var short: String
    var parts: [LessonPart]
    var sources: [Source]
}

enum Lessons {
    private static let nhsFluids = Source(name: "NHS: Water, drinks and hydration", url: "https://www.nhs.uk/live-well/eat-well/food-guidelines-and-food-labels/water-drinks-nutrition/")
    private static let nhsFibre = Source(name: "NHS: More fibre in your diet", url: "https://www.nhs.uk/live-well/eat-well/digestive-health/how-to-get-more-fibre-into-your-diet/")
    private static let nhsStarch = Source(name: "NHS: Starchy foods and carbohydrates", url: "https://www.nhs.uk/live-well/eat-well/food-types/starchy-foods-and-carbohydrates/")
    private static let nhsFat = Source(name: "NHS: Different fats", url: "https://www.nhs.uk/live-well/eat-well/food-types/different-fats-nutrition/")
    private static let nhsMove = Source(name: "NHS: Physical activity for adults", url: "https://www.nhs.uk/live-well/exercise/physical-activity-guidelines-for-adults-aged-19-to-64/")
    private static let nhsLose = Source(name: "NHS: Tips to help you lose weight", url: "https://www.nhs.uk/live-well/healthy-weight/managing-your-weight/tips-to-help-you-lose-weight/")
    private static let nhsD = Source(name: "NHS: Vitamin D", url: "https://www.nhs.uk/conditions/vitamins-and-minerals/vitamin-d/")
    private static let nhsB = Source(name: "NHS: B vitamins", url: "https://www.nhs.uk/conditions/vitamins-and-minerals/vitamin-b/")
    private static let nhsPregnancy = Source(name: "NHS: Foods to avoid in pregnancy", url: "https://www.nhs.uk/pregnancy/keeping-well/foods-to-avoid/")
    private static let fdaLabel = Source(name: "FDA: The Nutrition Facts label", url: "https://www.fda.gov/food/nutrition-facts-label/how-understand-and-use-nutrition-facts-label")
    private static let fdaCaffeine = Source(name: "FDA: How much caffeine is too much?", url: "https://www.fda.gov/consumers/consumer-updates/spilling-beans-how-much-caffeine-too-much")
    private static let issnProtein = Source(name: "ISSN: Protein and exercise (2017)", url: "https://pmc.ncbi.nlm.nih.gov/articles/PMC5477153/")
    private static let issnCreatine = Source(name: "ISSN: Creatine (2017)", url: "https://pmc.ncbi.nlm.nih.gov/articles/PMC5469049/")
    private static let issnCaffeine = Source(name: "ISSN: Caffeine and exercise (2021)", url: "https://pmc.ncbi.nlm.nih.gov/articles/PMC7777221/")
    private static let medline = Source(name: "MedlinePlus: Fluid and electrolyte balance", url: "https://medlineplus.gov/fluidandelectrolytebalance.html")

    static let all: [Lesson] = [
        Lesson(id: "calories", shelf: .basics, emoji: "🔥", title: "What is a calorie?", short: "Energy, not good or bad", parts: [
            LessonPart(title: "The idea", text: "A calorie measures energy. Your body uses it to breathe, think, move and train."),
            LessonPart(title: "How it adds up", text: "Eat about what you use and your weight stays similar. Eat more over many weeks and it tends to rise. Eat less and it tends to fall."),
            LessonPart(title: "Good to know", text: "Your number is an estimate. One bigger or smaller day changes very little, so look at the week."),
        ], sources: [nhsLose]),
        Lesson(id: "protein", shelf: .basics, emoji: "🍗", title: "Protein made simple", short: "Builds and repairs muscle", parts: [
            LessonPart(title: "What it does", text: "Protein gives your body the material to repair and build muscle, especially with strength training."),
            LessonPart(title: "How much", text: "For most people who train, 1.4 to 2.0 g a day for each kg of body weight is enough. If you have kidney disease, ask your doctor first."),
            LessonPart(title: "Easy way", text: "Spread it out: roughly 20 to 40 g at each meal. Eggs, chicken, fish, yogurt, tofu, beans and lentils all count."),
        ], sources: [issnProtein]),
        Lesson(id: "carbs", shelf: .basics, emoji: "🍚", title: "Carbs are not the enemy", short: "Fuel for your day", parts: [
            LessonPart(title: "What they do", text: "Carbs are a main source of energy. Starchy foods like rice, oats, bread and potatoes can be a bit over a third of what you eat."),
            LessonPart(title: "Pick well", text: "Wholegrains and potatoes with the skin on have more fibre and keep you full longer."),
        ], sources: [nhsStarch]),
        Lesson(id: "fat", shelf: .basics, emoji: "🥑", title: "Fats, good and less good", short: "You need some every day", parts: [
            LessonPart(title: "Mostly choose", text: "Unsaturated fats: olive and rapeseed oil, avocado, nuts and oily fish."),
            LessonPart(title: "Keep smaller", text: "Saturated fats: butter, cream, cheese, fatty meat, coconut and palm oil. A guide is up to 30 g a day for men and 20 g for women."),
        ], sources: [nhsFat]),
        Lesson(id: "fibre", shelf: .basics, emoji: "🥦", title: "Fibre, slowly", short: "Good for your gut", parts: [
            LessonPart(title: "How much", text: "The guide for adults is 30 g a day. Most people eat about 20 g."),
            LessonPart(title: "Go step by step", text: "Adding a lot at once can make you bloated. Add a little each week and drink enough."),
        ], sources: [nhsFibre]),
        Lesson(id: "water", shelf: .basics, emoji: "💧", title: "Drinking enough", short: "6 to 8 glasses is a guide", parts: [
            LessonPart(title: "What counts", text: "Water, lower-fat milk, and tea or coffee without much sugar all count."),
            LessonPart(title: "When you need more", text: "Hot days, long exercise, being ill, pregnancy and breastfeeding."),
        ], sources: [nhsFluids]),
        Lesson(id: "labels", shelf: .basics, emoji: "🏷️", title: "Read a food label", short: "Three quick checks", parts: [
            LessonPart(title: "1. Serving size", text: "Every number is for one serving, not the whole pack. It isn't advice on how much to eat."),
            LessonPart(title: "2. Low or high", text: "On US labels, 5% Daily Value or less is low and 20% or more is high."),
            LessonPart(title: "3. Compare", text: "Put two products side by side. For fibre, higher is better. For salt, added sugar and saturated fat, lower is better."),
        ], sources: [fdaLabel]),
        Lesson(id: "muscle", shelf: .goals, emoji: "💪", title: "How muscle grows", short: "Train, eat, rest, repeat", parts: [
            LessonPart(title: "Training comes first", text: "Strength work tells muscle to grow. Work all the major muscle groups at least 2 days a week."),
            LessonPart(title: "Then food", text: "Enough total energy and protein help it happen. No food grows one particular muscle."),
            LessonPart(title: "And rest", text: "The effect of a workout lasts at least a day, so you don't have to rush a shake."),
        ], sources: [nhsMove, issnProtein]),
        Lesson(id: "loss", shelf: .goals, emoji: "🌿", title: "Losing weight gently", short: "Slow is what lasts", parts: [
            LessonPart(title: "A steady pace", text: "About 1 to 2 lb (0.5 to 1 kg) a week is a common guide. Sudden diets are not advised."),
            LessonPart(title: "Keep your muscle", text: "Eat enough protein and keep some strength training."),
            LessonPart(title: "Ask for help", text: "Talk to a doctor or dietitian first if you're pregnant, have a health condition, or if food and weight worry you a lot."),
        ], sources: [nhsLose, issnProtein]),
        Lesson(id: "whey", shelf: .supplements, emoji: "🥤", title: "Whey protein", short: "Handy, not required", parts: [
            LessonPart(title: "What it does", text: "It's protein from milk, in powder form. It helps you reach your daily protein when meals fall short."),
            LessonPart(title: "Food first", text: "Active people can get all their protein from normal food. Yogurt, eggs, tofu or tuna do the same job."),
            LessonPart(title: "Take care", text: "It contains milk, so avoid it with a milk allergy. Ask your doctor first if you have kidney problems."),
        ], sources: [issnProtein]),
        Lesson(id: "creatine", shelf: .supplements, emoji: "⚡️", title: "Creatine", short: "Well studied for hard training", parts: [
            LessonPart(title: "What it does", text: "It helps with short, hard efforts like lifting and sprinting, so you can train a little harder."),
            LessonPart(title: "Is it safe?", text: "The research finds it well tolerated by healthy people. Some people gain a little weight at first, mostly water."),
            LessonPart(title: "Take care", text: "Follow the pack. Ask a doctor first if you're pregnant, take medicine or have kidney problems. Meat and fish contain some naturally."),
        ], sources: [issnCreatine]),
        Lesson(id: "caffeine", shelf: .supplements, emoji: "☕️", title: "Caffeine", short: "Helps training, can hurt sleep", parts: [
            LessonPart(title: "What it does", text: "It can improve endurance, strength and focus. It's often taken about an hour before exercise."),
            LessonPart(title: "How much is too much", text: "Up to 400 mg a day is generally fine for most adults: about two to three 12 oz coffees. In pregnancy, keep it to 200 mg or less."),
            LessonPart(title: "Take care", text: "It can cause anxiety and poor sleep. Never use pure caffeine powder: a small mistake can be deadly."),
        ], sources: [fdaCaffeine, issnCaffeine, nhsPregnancy]),
        Lesson(id: "electrolytes", shelf: .supplements, emoji: "🧂", title: "Electrolytes", short: "Mostly for long, sweaty days", parts: [
            LessonPart(title: "What they are", text: "Minerals such as sodium, potassium and magnesium that keep your body's fluids in balance."),
            LessonPart(title: "Who might need them", text: "For everyday training, water and normal meals are usually enough. Heavy sweating, vomiting or diarrhoea can upset the balance."),
            LessonPart(title: "Take care", text: "Ask a doctor before using them if you have heart, kidney or blood pressure problems. Drinking far too much water can be harmful too."),
        ], sources: [medline]),
        Lesson(id: "vitamins", shelf: .supplements, emoji: "☀️", title: "Vitamins D and B12", short: "The two worth checking", parts: [
            LessonPart(title: "Vitamin D", text: "UK advice is to consider 10 micrograms (400 IU) a day in autumn and winter, or all year if you're rarely in the sun or have dark skin. Don't go over 100 micrograms (4,000 IU) a day."),
            LessonPart(title: "Vitamin B12", text: "It's in meat, fish, milk and eggs, not naturally in plants. If you're vegan, look for fortified foods or a supplement."),
            LessonPart(title: "Take care", text: "More is not better. If you're often tired, ask for a blood test instead of guessing."),
        ], sources: [nhsD, nhsB]),
    ]

    /// Same lessons for everyone. The one closest to their goal comes first.
    static func onShelf(_ shelf: Lesson.Shelf, goal: Goal) -> [Lesson] {
        let first = goal == .fatLoss ? "loss" : "muscle"
        let list = all.filter { $0.shelf == shelf }
        return list.filter { $0.id == first } + list.filter { $0.id != first }
    }

    /// The person's own number, when a lesson is about one.
    static func yours(_ id: String, _ t: Targets) -> String? {
        switch id {
        case "calories": "Your estimate: about \(t.calories.formatted()) kcal a day"
        case "protein": "Your estimate: about \(t.protein) g a day"
        case "carbs": "Your estimate: about \(t.carbs) g a day"
        case "fat": "Your estimate: about \(t.fat) g a day"
        default: nil
        }
    }
}
