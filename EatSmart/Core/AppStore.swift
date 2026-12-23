import Foundation
import SwiftUI

enum AppTab: Hashable { case home, recipes, plan, shopping, profile }

enum MascotMood: Equatable { case celebrate, oops }

/// Everything the app remembers, saved on the device.
private struct SavedState: Codable {
    var profile = Profile()
    var onboarded = false
    var onboardingStep = 0
    var plan: [PlanDay] = []
    var favorites: Set<String> = []
    var checked: Set<String> = []
    var pantry: [PantryItem] = []
    var weights: [WeightEntry] = []
    var water: [String: Int] = [:]
    var cooked = 0
    // Optional, so data saved by older versions still loads.
    var programStart: Date?
    var programDays: Int?
    var programBasis: Int?
    var treats: [Treat]?
    var batchCooked: Set<String>?
    var startWeight: Double?
    var startGoal: Goal?
    var cart: [ChosenRecipe]?
    var cartWeek: Int?
    var extras: [String: Int]?
    var paceRules: Int?
    var lastVisit: Date?
    var missedDays: Int?
    var quietStart: Bool?
    var wonDay: Int?
    var reminders: ReminderSettings?
    var lessonsRead: Set<String>?
}

@MainActor
final class AppStore: ObservableObject {
    @Published var profile = Profile() { didSet { save() } }
    @Published var onboarded = false { didSet { save() } }
    @Published var onboardingStep = 0 { didSet { save() } }
    @Published var plan: [PlanDay] = [] { didSet { save() } }
    @Published var favorites: Set<String> = [] { didSet { save() } }
    @Published var checked: Set<String> = [] { didSet { save() } }
    @Published var pantry: [PantryItem] = [] { didSet { save() } }
    @Published var weights: [WeightEntry] = [] { didSet { save() } }
    @Published var water: [String: Int] = [:] { didSet { save() } }
    @Published var cooked = 0 { didSet { save() } }

    /// The day the plan started, its length in days, and the estimate that length came from.
    @Published private(set) var programStart: Date? { didSet { save() } }
    @Published private(set) var programDays = 0 { didSet { save() } }
    private var programBasis = 0
    @Published private(set) var treats: [Treat] = [] { didSet { save() } }
    /// Weight when the plan, or the current goal, started.
    @Published private(set) var startWeight = 0.0 { didSet { save() } }
    private var startGoal: Goal?
    /// What the person wants to cook. The shopping list is made from these and nothing else.
    @Published private(set) var cart: [ChosenRecipe] = [] { didSet { save() } }
    private var cartWeek = 0
    /// Foods added to the list without a recipe: how many packs of each.
    @Published private(set) var extras: [String: Int] = [:] { didSet { save() } }
    /// Weekly dishes already cooked, as "week-recipe".
    @Published private(set) var batchCooked: Set<String> = [] { didSet { save() } }

    // Sprout as a companion
    private var lastVisit: Date?
    /// Days Sprout went without company and nobody has helped him since.
    @Published private(set) var missedDays = 0 { didSet { save() } }
    /// True when the person doesn't want Sprout's hello as the app opens.
    @Published var quietStart = false { didSet { save() } }
    @Published var reminders = ReminderSettings() { didSet { save() } }
    @Published private(set) var lessonsRead: Set<String> = [] { didSet { save() } }
    private var wonDay = -1
    private var greeted = false
    /// The hello on screen, and the finished day being celebrated.
    @Published private(set) var hello: Buddy?
    @Published private(set) var dayWon: Int?
    /// Bumps when a finished day or a cooked recipe has just been closed: a fair time to ask for a rating. Not saved.
    @Published private(set) var goodMoments = 0

    /// The selected tab, so any screen can send people to another one. Not saved.
    @Published var tab: AppTab = .home

    /// Bumps whenever the mascot should react.
    @Published var mascotTick = 0
    private(set) var mascotMood: MascotMood = .celebrate

    private var loading = false
    private let box: AppStorageBox
    private let now: () -> Date

    /// Something the person should know about their saved data.
    @Published var storageProblem: StorageProblem?

    init(storage: AppStorageBox = FileBox(), now: @escaping () -> Date = Date.init) {
        box = storage
        self.now = now
        let copies = storage.copies()
        var oldPace = false
        let readable = copies.enumerated().lazy.compactMap { i, data in (try? JSONDecoder().decode(SavedState.self, from: data)).map { (i, $0) } }.first
        if let (index, state) = readable {
            if index > 0, (try? JSONDecoder().decode(SavedState.self, from: copies[0])) == nil {
                box.setAside()
                storageProblem = .restoredOlderCopy
            }
            apply(state)
            oldPace = (state.paceRules ?? 1) < 2
        } else if !copies.isEmpty {
            box.setAside()
            storageProblem = .unreadable
        }
        openNewDays()
        if oldPace { correctLength() }
    }

    /// The pace of gaining and losing was corrected. A plan already running gets its new length from today;
    /// this week's meals stay, because the person may have shopped for them.
    private func correctLength() {
        let estimate = ProgramEngine.estimate(for: profile).days
        guard programStart != nil, !programFinished, profile.goal == .muscle || profile.goal == .fatLoss, estimate != programBasis else { return }
        programBasis = estimate
        programDays = max(todayIndex + estimate, (plan.last?.id ?? 0) + 1)
    }

    private func apply(_ s: SavedState) {
        loading = true
        profile = s.profile; onboarded = s.onboarded; onboardingStep = s.onboardingStep
        plan = s.plan; favorites = s.favorites; checked = s.checked; pantry = s.pantry
        weights = s.weights; water = s.water; cooked = s.cooked
        programStart = s.programStart; programDays = s.programDays ?? 0; programBasis = s.programBasis ?? 0
        treats = s.treats ?? []; batchCooked = s.batchCooked ?? []
        startGoal = s.startGoal ?? s.profile.goal
        cart = s.cart ?? []; cartWeek = s.cartWeek ?? 0; extras = s.extras ?? [:]
        lastVisit = s.lastVisit; missedDays = s.missedDays ?? 0; quietStart = s.quietStart ?? false; wonDay = s.wonDay ?? -1
        reminders = s.reminders ?? ReminderSettings(); lessonsRead = s.lessonsRead ?? []
        if s.cart == nil { checked = [] }
        startWeight = s.startWeight ?? s.weights.first?.kg ?? s.profile.weightKg
        // A plan made before plans had a length keeps its days and gets one.
        if programStart == nil, let first = plan.first {
            programBasis = ProgramEngine.estimate(for: profile).days
            programDays = programBasis
            programStart = Calendar.current.startOfDay(for: first.date)
        }
        loading = false
        save()
    }

    private var state: SavedState {
        SavedState(profile: profile, onboarded: onboarded, onboardingStep: onboardingStep, plan: plan,
                   favorites: favorites, checked: checked, pantry: pantry, weights: weights, water: water, cooked: cooked,
                   programStart: programStart, programDays: programDays, programBasis: programBasis,
                   treats: treats, batchCooked: batchCooked, startWeight: startWeight, startGoal: startGoal,
                   cart: cart, cartWeek: cartWeek, extras: extras, paceRules: 2,
                   lastVisit: lastVisit, missedDays: missedDays, quietStart: quietStart, wonDay: wonDay,
                   reminders: reminders, lessonsRead: lessonsRead)
    }

    private func save() {
        guard !loading else { return }
        do {
            try box.write(JSONEncoder().encode(state))
            if storageProblem == .cannotSave { storageProblem = nil }
        } catch {
            if storageProblem != .cannotSave { storageProblem = .cannotSave }
        }
    }

    func markEntered(_ key: String, _ on: Bool) {
        var set = profile.entered ?? []
        if on { set.insert(key) } else { set.remove(key) }
        if set != profile.entered ?? [] { profile.entered = set }
    }

    func markRead(_ lesson: String) { if !lessonsRead.contains(lesson) { lessonsRead.insert(lesson) } }

    /// What the iPhone should remind about over the next days.
    var upcomingReminders: [Reminder] {
        guard onboarded else { return [] }
        return ReminderPlanner.plan(plan, settings: reminders, now: now()) { SampleData.recipe($0)?.title }
    }

    // MARK: Backup

    func backupData() -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(state)
    }

    /// A short description of a backup, or nil when the file isn't one.
    func describeBackup(_ data: Data) -> String? {
        guard let s = try? JSONDecoder().decode(SavedState.self, from: data), s.onboarded else { return nil }
        let name = s.profile.name.isEmpty ? "This person" : s.profile.name
        return "\(name), \(s.profile.goal.label.lowercased()), with \(s.plan.count) days of meals and \(s.weights.count) weigh-in\(s.weights.count == 1 ? "" : "s")."
    }

    func restoreBackup(_ data: Data) -> Bool {
        guard describeBackup(data) != nil, let s = try? JSONDecoder().decode(SavedState.self, from: data) else { return false }
        apply(s)
        storageProblem = storageProblem == .cannotSave ? .cannotSave : nil
        openNewDays()
        if (s.paceRules ?? 1) < 2 { correctLength() }
        react(.celebrate)
        return true
    }

    func react(_ mood: MascotMood) {
        mascotMood = mood
        mascotTick += 1
    }

    func resetEverything() {
        loading = true
        profile = Profile(); onboarded = false; onboardingStep = 0; plan = []; favorites = []
        checked = []; pantry = []; weights = []; water = [:]; cooked = 0
        programStart = nil; programDays = 0; programBasis = 0; treats = []; batchCooked = []; startWeight = 0; startGoal = nil; cart = []; cartWeek = 0; extras = [:]
        lastVisit = nil; missedDays = 0; quietStart = false; wonDay = -1; hello = nil; dayWon = nil
        reminders = ReminderSettings(); lessonsRead = []
        loading = false
        do { try box.clear() } catch { storageProblem = .cannotSave }
    }

    // MARK: Nutrition

    var targets: Targets { NutritionEngine.targets(for: profile) }

    func macros(_ m: PlannedMeal) -> Macros {
        if let own = m.own { return Macros(kcal: Double(own.kcal), protein: Double(own.protein)) }
        guard let r = SampleData.recipe(m.recipeID) else { return Macros() }
        return Macros(kcal: Double(r.kcal) * m.servings, protein: Double(r.protein) * m.servings,
                      carbs: Double(r.carbs) * m.servings, fat: Double(r.fat) * m.servings)
    }

    func macros(_ day: PlanDay, doneOnly: Bool = false) -> Macros {
        day.meals.filter { !doneOnly || $0.done }.reduce(Macros()) { $0 + macros($1) }
    }

    var today: PlanDay? {
        plan.first { $0.id == todayIndex }
    }

    // MARK: Recipes

    /// Recipes this person can eat. Allergies are hard constraints.
    var eligible: [Recipe] {
        let dislikes = profile.dislikes.lowercased().split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        return SampleData.recipes.filter { r in
            r.diets.contains(profile.diet)
                && Set(r.allergens).isDisjoint(with: profile.allergies)
                && Set(r.needs).isSubset(of: profile.equipment)
                && !dislikes.contains { d in r.ingredients.contains { $0.name.lowercased().contains(d) } || r.title.lowercased().contains(d) }
        }
    }

    /// Takes in recipes from the server. A meal still to come whose recipe no longer suits this person,
    /// for example because an allergen was corrected, is swapped for one that does.
    func useRecipes(_ catalog: RecipeCatalog) {
        objectWillChange.send()
        let before = Set(eligible.map(\.id))
        keepingTicks {
            SampleData.use(catalog)
            let pool = eligible, person = profile
            let lost = before.subtracting(pool.map(\.id))
            guard !lost.isEmpty else { return }
            cart.removeAll { lost.contains($0.id) }
            var days = plan
            for d in days.indices where days[d].id >= todayIndex {
                days[d].meals = days[d].meals.compactMap { meal in
                    guard lost.contains(meal.recipeID), !meal.done, meal.own == nil else { return meal }
                    let used = Set(days[d].meals.map(\.recipeID))
                    let fitting = pool.filter { $0.meal == meal.meal }
                    let fresh = fitting.filter { !used.contains($0.id) }
                    guard let r = (fresh.isEmpty ? fitting : fresh).max(by: { ProgramEngine.fit($0, for: person) < ProgramEngine.fit($1, for: person) }) else { return nil }
                    var swapped = meal
                    let kcal = Double(SampleData.recipe(meal.recipeID)?.kcal ?? r.kcal) * meal.servings
                    swapped.recipeID = r.id
                    swapped.servings = max(0.5, (kcal / Double(r.kcal) * 4).rounded() / 4)
                    return swapped
                }
            }
            if days != plan { plan = days }
        }
    }

    func toggleFavorite(_ id: String) {
        if favorites.contains(id) { favorites.remove(id) } else { favorites.insert(id) }
    }

    // MARK: Meal plan

    private var slots: [MealType] {
        switch profile.mealsPerDay {
        case ...2: [.lunch, .dinner]
        case 3: [.breakfast, .lunch, .dinner]
        case 4: [.breakfast, .lunch, .dinner, .snack]
        default: [.breakfast, .snack, .lunch, .dinner, .snack]
        }
    }

    /// Days since the plan started. 0 is the first day.
    var todayIndex: Int {
        guard let start = programStart else { return 0 }
        let today = Calendar.current.startOfDay(for: now())
        return max(0, Calendar.current.dateComponents([.day], from: start, to: today).day ?? 0)
    }
    var programFinished: Bool { programDays > 0 && todayIndex >= programDays }
    var programEnd: Date? { programDays > 0 ? date(ofDay: programDays - 1) : nil }

    func date(ofDay day: Int) -> Date {
        let start = programStart ?? Calendar.current.startOfDay(for: now())
        return Calendar.current.date(byAdding: .day, value: day, to: start) ?? start
    }

    /// Days open by date, so a missed day never holds anyone back.
    func isUnlocked(_ day: Int) -> Bool { day >= 0 && day <= todayIndex && day < programDays }

    func isComplete(_ day: Int) -> Bool {
        plan.first { $0.id == day }.map { !$0.meals.isEmpty && $0.meals.allSatisfy(\.done) } ?? false
    }

    private func days(inWeek week: Int) -> Range<Int> {
        let first = min(week * 7, programDays)
        return first..<min(first + 7, programDays)
    }

    var currentWeek: [PlanDay] {
        let range = days(inWeek: min(todayIndex, max(programDays - 1, 0)) / 7)
        return plan.filter { range.contains($0.id) }
    }

    var canBuildPlan: Bool {
        let pool = eligible
        return slots.allSatisfy { slot in pool.contains { $0.meal == slot } }
    }

    /// Starts a new plan today: its length comes from the person's goal, and the first week is ready at once.
    @discardableResult
    func generatePlan() -> Bool {
        guard canBuildPlan else {
            react(.oops)
            return false
        }
        programBasis = ProgramEngine.estimate(for: profile).days
        programDays = programBasis
        programStart = Calendar.current.startOfDay(for: now())
        treats = []
        batchCooked = []
        startGoal = profile.goal
        startWeight = profile.weightKg
        plan = bestDays(days(inWeek: 0))
        cart = []
        cartWeek = 0
        checked = []
        wonDay = -1
        react(.celebrate)
        return true
    }

    /// Prepares each week when it begins. Call when the app opens and when the date changes.
    func openNewDays() {
        objectWillChange.send()
        // A new week starts with an empty list.
        if todayIndex / 7 > cartWeek {
            cartWeek = todayIndex / 7
            cart = []
            extras = [:]
            checked = []
        }
        guard programStart != nil, programDays > 0, canBuildPlan else { return }
        let lastWeek = min(todayIndex, programDays - 1) / 7
        var added: [PlanDay] = []
        for week in 0...lastWeek {
            let missing = days(inWeek: week).filter { day in !plan.contains { $0.id == day } }
            if let first = missing.first, let last = missing.last { added += bestDays(first..<last + 1) }
        }
        guard !added.isEmpty else { return }
        plan = (plan + added).sorted { $0.id < $1.id }
    }

    /// New suggestions for the rest of this week. Days gone by, and a day already started, stay as they are.
    @discardableResult
    func refreshWeek() -> Bool {
        guard canBuildPlan, !programFinished else {
            react(.oops)
            return false
        }
        let started = today?.meals.contains { $0.done } ?? false
        let first = started ? todayIndex + 1 : todayIndex
        let last = days(inWeek: todayIndex / 7).upperBound
        guard first < last else { return true }
        let old = plan.filter { (first..<last).contains($0.id) }.flatMap(\.meals).map(\.recipeID)
        keepingTicks {
            var fresh = bestDays(first..<last)
            // Food that is already cooked stays on the plan.
            for shift in 1...3 where fresh.flatMap(\.meals).map(\.recipeID) == old { fresh = bestDays(first..<last, shift: shift) }
            for d in fresh.indices {
                guard let before = plan.first(where: { $0.id == fresh[d].id }) else { continue }
                for n in fresh[d].meals.indices {
                    if let kept = before.meals.first(where: { $0.meal == fresh[d].meals[n].meal && isCooked($0, day: before.id) }) { fresh[d].meals[n] = kept }
                }
            }
            plan = plan.filter { !(first..<last).contains($0.id) } + fresh
            plan.sort { $0.id < $1.id }
        }
        react(.celebrate)
        return true
    }

    /// After the profile changes: new suggestions, and a new length only if the estimate itself changed.
    @discardableResult
    func applyProfileChanges() -> Bool {
        guard programStart != nil, !programFinished else { return generatePlan() }
        guard canBuildPlan else {
            react(.oops)
            return false
        }
        let estimate = ProgramEngine.estimate(for: profile).days
        if estimate != programBasis {
            programBasis = estimate
            programDays = todayIndex + estimate
        }
        // A new goal is measured from today's weight.
        if startGoal != profile.goal {
            startGoal = profile.goal
            startWeight = profile.weightKg
        }
        // Allergies and diet always win, also over earlier choices.
        let allowed = Set(eligible.map(\.id))
        keepingTicks {
            cart.removeAll { !allowed.contains($0.id) }
            extras = extras.filter { name, _ in Foods.named(name).map(suits) ?? false }
        }
        plan.removeAll { $0.id >= programDays }
        openNewDays()
        return refreshWeek()
    }

    /// Starts from the days best suited to the goal, then keeps making the single swap that helps most,
    /// weighing budget first, then fibre, variety, calories and fit to the goal.
    private func bestDays(_ range: Range<Int>, shift: Int = 0) -> [PlanDay] {
        let pool = eligible
        let person = profile
        if person.style == .weekly, let days = batchDays(range, pool: pool, shift: shift) { return days }
        let budget = profile.weeklyBudget * Double(range.count) / 7
        let target = Double(targets.calories)
        let fiberLimit = ProgramEngine.fiberLimit(calories: targets.calories)
        // The same dish at most about every other day.
        let maxRepeats = range.count / 2 + 1
        // Food lovers were promised variety, so repeats weigh more for them.
        let repeatCost = person.persona == .foodie ? 25.0 : 6.0
        let recipes = Dictionary(uniqueKeysWithValues: pool.map { ($0.id, $0) })
        let fits = recipes.mapValues { ProgramEngine.fit($0, for: person) }

        func penalty(_ days: [PlanDay]) -> Double {
            var total = 0.0, cost = 0.0
            var uses: [String: Int] = [:]
            for day in days {
                var fiber = 0.0, kcal = 0.0
                for m in day.meals {
                    guard let r = recipes[m.recipeID] else { continue }
                    cost += r.costPerServing * m.servings
                    fiber += Double(r.fiber) * m.servings
                    kcal += Double(r.kcal) * m.servings
                    total -= (fits[r.id] ?? 0) * 3
                    uses[r.id, default: 0] += 1
                }
                let over = max(0, fiber - fiberLimit)
                total += over * 2 + over * over * 0.05 + abs(kcal - target) * 0.003
            }
            for n in uses.values { total += Double(max(0, n - maxRepeats)) * repeatCost + Double(n * n) * 0.04 }
            return total + (cost > budget ? 50 + (cost - budget) * 200 : 0)
        }

        func improve(_ start: [PlanDay]) -> (days: [PlanDay], value: Double) {
        var days = start
        var current = penalty(days)
        for _ in 0..<80 {
            var best: (day: Int, meal: Int, new: PlannedMeal, value: Double)?
            for d in days.indices {
                for n in days[d].meals.indices {
                    let meal = days[d].meals[n], kcal = macros(meal).kcal
                    for r in pool where r.meal == meal.meal && r.id != meal.recipeID {
                        var trial = days
                        trial[d].meals[n].recipeID = r.id
                        trial[d].meals[n].servings = max(0.5, (kcal / Double(r.kcal) * 4).rounded() / 4)
                        let value = penalty(trial)
                        if value < (best?.value ?? current) - 0.001 { best = (d, n, trial[d].meals[n], value) }
                    }
                }
            }
            guard let swap = best else { break }
            days[swap.day].meals[swap.meal] = swap.new
            current = swap.value
        }
        return (days, current)
        }

        // One swap at a time can get stuck, so also start from cheap, low-fibre days and keep the best result.
        let ideal = buildDays(range, pool: pool, shift: shift)
        var best = improve(ideal)
        for fiberWeight in [0.05, 0.12, 0.25] where best.value > 0 || weeklyCost(of: best.days) > budget {
            func strain(_ r: Recipe) -> Double { (r.costPerServing + Double(r.fiber) * fiberWeight) / Double(max(r.kcal, 1)) }
            var start = ideal
            for d in start.indices {
                for n in start[d].meals.indices {
                    let meal = start[d].meals[n]
                    guard let r = pool.filter({ $0.meal == meal.meal }).min(by: { strain($0) < strain($1) }) else { continue }
                    start[d].meals[n].recipeID = r.id
                    start[d].meals[n].servings = max(0.5, (macros(meal).kcal / Double(r.kcal) * 4).rounded() / 4)
                }
            }
            let other = improve(start)
            if other.value < best.value { best = other }
        }
        return best.days
    }

    /// Today has clearly more fibre than usual, which happens when a tight budget leans on beans and lentils.
    var isFiberHigh: Bool { Double(fiberToday) > ProgramEngine.fiberLimit(calories: targets.calories) + 5 }

    func fiber(of day: PlanDay) -> Double {
        day.meals.filter { $0.own == nil }.reduce(0) { $0 + Double(SampleData.recipe($1.recipeID)?.fiber ?? 0) * $1.servings }
    }

    /// One easy lunch and one easy dinner for the whole week, both freezer-friendly, so one session covers it.
    /// Picks the best pair that fits the budget and avoids last week's dishes when it can.
    private func batchDays(_ range: Range<Int>, pool: [Recipe], shift: Int) -> [PlanDay]? {
        let person = profile
        func ranked(_ meal: MealType) -> [Recipe] {
            pool.filter { $0.meal == meal }.sorted { ProgramEngine.fit($0, for: person) > ProgramEngine.fit($1, for: person) }
        }
        let lunches = ranked(.lunch).filter(\.freezes), dinners = ranked(.dinner).filter(\.freezes)
        guard !lunches.isEmpty, !dinners.isEmpty else { return nil }
        // Breakfast and snacks stay fresh, so they should need no real cooking.
        func easy(_ meal: MealType) -> [Recipe] {
            let all = ranked(meal), quick = all.filter { $0.cook == 0 }
            return Array((quick.isEmpty ? all : quick).prefix(2))
        }
        let breakfasts = easy(.breakfast), snacks = easy(.snack)
        let target = Double(targets.calories), budget = profile.weeklyBudget * Double(range.count) / 7

        var choices: [(days: [PlanDay], cost: Double, fit: Double, ids: Set<String>)] = []
        // Two breakfasts to alternate, or just the cheaper one when money is tight.
        let cheapest = breakfasts.min { $0.costPerServing / Double($0.kcal) < $1.costPerServing / Double($1.kcal) }
        let mornings = [breakfasts, cheapest.map { [$0] } ?? []].filter { !$0.isEmpty }
        for lunch in lunches {
            for dinner in dinners { for morning in mornings.isEmpty ? [[]] : mornings {
                let days = range.map { d -> PlanDay in
                    var meals = slots.enumerated().map { n, slot -> PlannedMeal in
                        let r: Recipe = switch slot {
                        case .lunch: lunch
                        case .dinner: dinner
                        case .breakfast: morning[d % morning.count]
                        case .snack: snacks[(d + n) % snacks.count]
                        }
                        return PlannedMeal(recipeID: r.id, meal: slot, servings: 1)
                    }
                    let base = meals.reduce(0.0) { $0 + macros($1).kcal }
                    let scale = min(max(target / max(base, 1), 0.5), 2.5)
                    for i in meals.indices { meals[i].servings = max(0.5, (scale * 4).rounded() / 4) }
                    return PlanDay(id: d, date: date(ofDay: d), meals: meals)
                }
                choices.append((days, weeklyCost(of: days), ProgramEngine.fit(lunch, for: person) + ProgramEngine.fit(dinner, for: person) + (morning.count > 1 ? 0.05 : 0), [lunch.id, dinner.id]))
            } }
        }
        // Within budget, keep the pairs with a normal amount of fibre, or the lowest there is.
        let limit = ProgramEngine.fiberLimit(calories: targets.calories)
        func meanFiber(_ days: [PlanDay]) -> Double { days.reduce(0) { $0 + fiber(of: $1) } / Double(max(days.count, 1)) }
        let inBudget = choices.filter { $0.cost <= budget }
        let lowest = inBudget.map { meanFiber($0.days) }.min() ?? 0
        let affordable = inBudget.filter { meanFiber($0.days) <= max(limit, lowest + 1) }.sorted { $0.fit > $1.fit }
        guard !affordable.isEmpty else { return choices.min { $0.cost < $1.cost }?.days }
        let lastWeek = Set(plan.filter { $0.id >= range.lowerBound - 7 && $0.id < range.lowerBound }.flatMap(\.meals).map(\.recipeID))
        let new = affordable.filter { $0.ids.isDisjoint(with: lastWeek) }
        let partly = affordable.filter { !$0.ids.isSubset(of: lastWeek) }
        let list = !new.isEmpty ? new : !partly.isEmpty ? partly : affordable
        return list[shift % list.count].days
    }

    private func buildDays(_ range: Range<Int>, pool: [Recipe], shift: Int) -> [PlanDay] {
        let target = Double(targets.calories)
        let person = profile
        return range.map { d in
            var meals: [PlannedMeal] = []
            for (n, slot) in slots.enumerated() {
                let options = pool.filter { $0.meal == slot }
                    .sorted { ProgramEngine.fit($0, for: person) > ProgramEngine.fit($1, for: person) }
                    .prefix(profile.persona == .foodie ? 6 : 4)
                let pick = options[(d + n + shift) % options.count]
                meals.append(PlannedMeal(recipeID: pick.id, meal: slot, servings: 1))
            }
            // Scale portions so the day lands near the calorie target.
            let base = meals.reduce(0.0) { $0 + macros($1).kcal }
            let scale = min(max(target / max(base, 1), 0.5), 2.5)
            for idx in meals.indices {
                meals[idx].servings = max(0.5, (scale * 4).rounded() / 4)
            }
            return PlanDay(id: d, date: date(ofDay: d), meals: meals)
        }
    }

    // MARK: Weekly cooking

    private func batchKey(_ recipeID: String, day: Int) -> String { "\(day / 7)-\(recipeID)" }

    /// The dishes to cook in one go for the rest of this week.
    var batch: [BatchDish] {
        guard profile.style == .weekly else { return [] }
        var dishes: [BatchDish] = []
        for day in currentWeek where day.id >= todayIndex {
            for m in day.meals where !m.done && m.own == nil {
                guard let r = SampleData.recipe(m.recipeID), r.freezes else { continue }
                if let i = dishes.firstIndex(where: { $0.id == r.id }) {
                    dishes[i].servings += m.servings
                    dishes[i].days.append(day.id)
                } else {
                    dishes.append(BatchDish(recipe: r, servings: m.servings, days: [day.id]))
                }
            }
        }
        return dishes
    }

    func isCooked(_ meal: PlannedMeal, day: Int) -> Bool {
        meal.own == nil && batchCooked.contains(batchKey(meal.recipeID, day: day))
    }
    func isCooked(_ dish: BatchDish) -> Bool { batchCooked.contains(batchKey(dish.recipe.id, day: todayIndex)) }

    func setCooked(_ dish: BatchDish, _ on: Bool) {
        let key = batchKey(dish.recipe.id, day: todayIndex)
        if on {
            batchCooked.insert(key)
            react(.celebrate)
        } else {
            batchCooked.remove(key)
        }
    }

    // MARK: Goal

    /// Progress to the goal weight, when the goal has a sensible one.
    var weightJourney: WeightJourney? {
        let target = profile.targetWeightKg, healthyMin = 18.5 * pow(profile.heightCm / 100, 2)
        guard startWeight > 0, abs(target - startWeight) >= 0.5 else { return nil }
        switch profile.goal {
        case .muscle where target > startWeight, .fatLoss where target < startWeight && target >= healthyMin:
            return WeightJourney(start: startWeight, now: profile.weightKg, target: target)
        default: return nil
        }
    }

    /// Clearly more than about 1 kg a week, after at least two weeks.
    var losingFast: Bool {
        profile.goal == .fatLoss && todayIndex >= 14 && startWeight - profile.weightKg > Double(todayIndex) / 7 + 1
    }

    var fiberToday: Int {
        Int(today.map(fiber(of:)) ?? 0)
    }

    var extraSnack: PlannedMeal? { today?.meals.first { $0.extra == true } }

    /// Energy for gaining, fibre for losing, protein for recomposition, carbs for sport.
    var suggestedSnack: Recipe? {
        func score(_ r: Recipe) -> Double {
            switch profile.goal {
            case .muscle: Double(r.kcal)
            case .fatLoss: Double(r.fiber) / Double(r.kcal)
            case .recomp: Double(r.protein) / Double(r.kcal)
            case .performance: Double(r.carbs)
            }
        }
        return eligible.filter { $0.meal == .snack }.max { score($0) < score($1) }
    }

    func addExtraSnack() {
        guard extraSnack == nil, let snack = suggestedSnack, let d = plan.firstIndex(where: { $0.id == todayIndex }) else { return }
        keepingTicks {
            plan[d].meals.append(PlannedMeal(recipeID: snack.id, meal: .snack, servings: 1, extra: true))
            adjust(snack.id, by: 1)
        }
        react(.celebrate)
    }

    func removeExtraSnack() {
        guard let d = plan.firstIndex(where: { $0.id == todayIndex }) else { return }
        keepingTicks {
            for m in plan[d].meals where m.extra == true && !m.done && isChosen(m.recipeID) { adjust(m.recipeID, by: -m.servings) }
            plan[d].meals.removeAll { $0.extra == true && !$0.done }
        }
    }

    // MARK: Treats

    static let daysPerTreat = 3
    /// Days with at least one meal ticked. They don't need to be in a row, so a missed day costs nothing.
    var activeDays: Int { plan.filter { $0.meals.contains(where: \.done) }.count }
    var treatsReady: Int { max(0, activeDays / Self.daysPerTreat - treats.count) }
    var daysToNextTreat: Int { Self.daysPerTreat - activeDays % Self.daysPerTreat }

    func enjoy(_ name: String, _ emoji: String) {
        guard treatsReady > 0 else { return }
        treats.append(Treat(name: name, emoji: emoji, day: todayIndex))
        react(.celebrate)
    }

    // MARK: Choosing meals

    /// Everything that fits this meal, best for the goal first. The order never depends on what is chosen.
    func options(for meal: PlannedMeal) -> [Recipe] {
        let person = profile
        var list = eligible.filter { $0.meal == meal.meal }
            .sorted { ProgramEngine.fit($0, for: person) > ProgramEngine.fit($1, for: person) }
        if !list.contains(where: { $0.id == meal.recipeID }), let current = SampleData.recipe(meal.recipeID) {
            list.insert(current, at: 0)
        }
        return list
    }

    /// How many ingredients of a recipe are neither on this week's list nor in the pantry.
    func extraItems(for recipe: Recipe) -> Int {
        let have = Set(cart.compactMap { SampleData.recipe($0.id) }.flatMap(\.ingredients).map(\.name) + pantry.map(\.name) + extras.keys)
        return recipe.ingredients.filter { !have.contains($0.name) }.count
    }

    /// Picks another suggestion and rescales the portion so the day's calories stay close.
    func replace(_ meal: PlannedMeal, with recipe: Recipe) {
        guard recipe.id != meal.recipeID || meal.own != nil else { return }
        var suggestion = meal
        suggestion.own = nil
        let servings = max(0.5, (macros(suggestion).kcal / Double(recipe.kcal) * 4).rounded() / 4)
        keepingTicks {
            // Picking it means they want it: swap the ingredients on the list too.
            if meal.own == nil, isChosen(meal.recipeID) { adjust(meal.recipeID, by: -meal.servings) }
            adjust(recipe.id, by: servings)
            update(meal) {
                $0.recipeID = recipe.id
                $0.servings = servings
                $0.own = nil
                $0.offList = nil
                $0.done = false
            }
        }
    }

    /// Logs something they had instead. It counts for the day and leaves the shopping list.
    func setOwn(_ meal: PlannedMeal, _ own: OwnMeal?) {
        let listed = own != nil && meal.own == nil && isChosen(meal.recipeID)
        keepingTicks {
            if listed { adjust(meal.recipeID, by: -meal.servings) }
            if own == nil, meal.offList == true { adjust(meal.recipeID, by: meal.servings) }
            update(meal) {
                if own == nil { $0.offList = nil } else if listed { $0.offList = true }
                $0.own = own
                $0.done = own != nil
            }
        }
        if own != nil { react(.celebrate); celebrateIfDayDone() }
    }

    func setServings(_ meal: PlannedMeal, _ value: Double) {
        let new = min(max(value, 0.5), 4)
        keepingTicks {
            if meal.own == nil, isChosen(meal.recipeID) { adjust(meal.recipeID, by: new - meal.servings) }
            update(meal) { $0.servings = new }
        }
    }

    func toggleDone(_ meal: PlannedMeal) {
        if meal.own != nil { return setOwn(meal, nil) }
        update(meal) { $0.done.toggle() }
        if !meal.done { react(.celebrate); celebrateIfDayDone() }
    }

    // MARK: Sprout

    var buddy: Buddy {
        let bmi = profile.weightKg / pow(profile.heightCm / 100, 2)
        return Buddy(name: profile.name, persona: profile.persona, goal: profile.goal, missed: missedDays,
                     steadyShape: losingFast || (profile.goal == .fatLoss && bmi < 18.5), dayDone: isComplete(todayIndex))
    }

    /// Call when the app comes to the front. Counts days away, and says hello on a fresh start or after a few hours.
    func checkIn() {
        let time = now()
        let calendar = Calendar.current
        var hoursAway = 0.0
        if let last = lastVisit {
            hoursAway = time.timeIntervalSince(last) / 3600
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: last), to: calendar.startOfDay(for: time)).day ?? 0
            if onboarded, days > 1 { missedDays = min(missedDays + days - 1, Buddy.mostMissed) }
        }
        lastVisit = time
        save()
        if onboarded, !quietStart, dayWon == nil, !greeted || hoursAway >= 4 { hello = buddy }
        greeted = true
    }

    /// Call when the app leaves the screen.
    func checkOut() { lastVisit = now(); save() }

    func playWithSprout() { hello = buddy }
    func helpedSprout() { missedDays = 0 }
    func closeBuddy() { hello = nil }
    func closeDayWon() {
        guard dayWon != nil else { return }
        dayWon = nil
        goodMoments += 1
    }

    /// Call when the person closes the "Nicely done!" screen.
    func finishedCooking() { goodMoments += 1 }

    /// Once a day, when the last meal of today is ticked.
    private func celebrateIfDayDone() {
        guard isComplete(todayIndex), wonDay != todayIndex else { return }
        wonDay = todayIndex
        dayWon = todayIndex
        save()
    }

    func add(_ recipe: Recipe, toDay day: Int) {
        guard let d = plan.firstIndex(where: { $0.id == day }) else { return }
        keepingTicks {
            plan[d].meals.append(PlannedMeal(recipeID: recipe.id, meal: recipe.meal, servings: 1))
            adjust(recipe.id, by: 1)
        }
    }

    /// Changes the plan but keeps bought items ticked, unless more of them is needed now.
    private func keepingTicks(_ change: () -> Void) {
        let before = Dictionary(uniqueKeysWithValues: shopping.map { ($0.id, $0.qty) })
        change()
        let after = Dictionary(uniqueKeysWithValues: shopping.map { ($0.id, $0.qty) })
        checked = checked.filter { id in after[id].map { $0 <= (before[id] ?? 0) + 0.01 } ?? false }
    }

    private func update(_ meal: PlannedMeal, _ change: (inout PlannedMeal) -> Void) {
        for d in plan.indices {
            if let m = plan[d].meals.firstIndex(where: { $0.id == meal.id }) {
                change(&plan[d].meals[m])
                return
            }
        }
    }

    // MARK: Shopping

    // Choosing what to cook

    func isChosen(_ id: String) -> Bool { cart.contains { $0.id == id } }
    func isChosen(_ recipe: Recipe) -> Bool { isChosen(recipe.id) }
    func chosenServings(_ recipe: Recipe) -> Double { cart.first { $0.id == recipe.id }?.servings ?? 0 }

    /// This week's suggestions that are still to come, each once.
    var weekIdeas: [Recipe] {
        var seen = Set<String>()
        return openMeals.compactMap { seen.insert($0.recipeID).inserted ? SampleData.recipe($0.recipeID) : nil }
    }
    private var openMeals: [PlannedMeal] {
        currentWeek.filter { $0.id >= todayIndex }.flatMap(\.meals).filter { !$0.done && $0.own == nil }
    }

    /// Enough for every time it is on the plan this week, otherwise the recipe as written.
    func suggestedServings(_ recipe: Recipe) -> Double {
        let planned = openMeals.filter { $0.recipeID == recipe.id }.reduce(0) { $0 + $1.servings }
        return planned > 0 ? planned : Double(recipe.servings)
    }

    /// "7 meals" when it covers what is planned, otherwise "2 servings".
    func amountText(_ recipe: Recipe, servings: Double) -> String {
        let times = openMeals.filter { $0.recipeID == recipe.id }.count
        if times > 0, abs(servings - suggestedServings(recipe)) < 0.01 { return "\(times) meal\(times == 1 ? "" : "s")" }
        return "\(Units.fraction(servings)) serving\(servings == 1 ? "" : "s")"
    }

    /// Zero servings takes it off the list.
    func choose(_ recipe: Recipe, servings: Double) {
        keepingTicks { adjust(recipe.id, by: servings - chosenServings(recipe)) }
    }

    func chooseWeekIdeas() {
        keepingTicks { for r in weekIdeas where !isChosen(r) { adjust(r.id, by: suggestedServings(r)) } }
        react(.celebrate)
    }

    private func adjust(_ id: String, by change: Double) {
        if let i = cart.firstIndex(where: { $0.id == id }) {
            let servings = cart[i].servings + change
            if servings < 0.01 { cart.remove(at: i) } else { cart[i].servings = servings }
        } else if change > 0 {
            cart.append(ChosenRecipe(id: id, servings: change))
        }
    }

    // Foods to buy without a recipe

    /// Fits this person's diet, allergies and dislikes.
    func suits(_ food: Food) -> Bool {
        let dislikes = profile.dislikes.lowercased().split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        return food.diets.contains(profile.diet) && Set(food.allergens).isDisjoint(with: profile.allergies)
            && !dislikes.contains { food.name.lowercased().contains($0) }
    }

    func setPacks(_ food: Food, _ packs: Int) {
        keepingTicks { extras[food.name] = packs > 0 ? min(packs, 20) : nil }
    }

    /// Puts bought foods in the pantry, which takes them off the shopping list.
    func bought(_ foods: [Receipt.Found]) {
        keepingTicks {
            for f in foods where f.packs > 0 {
                if let left = extras[f.food.name] { extras[f.food.name] = left > f.packs ? left - f.packs : nil }
                let qty = f.food.pack * Double(f.packs)
                if let i = pantry.firstIndex(where: { $0.name == f.food.name && $0.unit == f.food.unit }) { pantry[i].qty += qty }
                else { pantry.append(PantryItem(name: f.food.name, qty: qty, unit: f.food.unit)) }
            }
        }
        react(.celebrate)
    }

    /// Recipes that use at least one of these foods, the ones needing the fewest other things first.
    func recipes(using names: Set<String>) -> [(recipe: Recipe, missing: [String])] {
        eligible.compactMap { r -> (recipe: Recipe, missing: [String], used: Int)? in
            let missing = r.ingredients.map(\.name).filter { !names.contains($0) }
            let used = r.ingredients.count - missing.count
            return used > 0 ? (r, missing, used) : nil
        }
        .sorted { ($0.missing.count, -$0.used, -$0.recipe.protein) < ($1.missing.count, -$1.used, -$1.recipe.protein) }
        .map { ($0.recipe, $0.missing) }
    }

    /// Adds up every ingredient, merges the same ones and leaves out what is in the pantry.
    func shoppingList(for days: [PlanDay]) -> [ShoppingItem] {
        shoppingList(for: days.flatMap(\.meals).filter { $0.own == nil }.map { ChosenRecipe(id: $0.recipeID, servings: $0.servings) })
    }

    func shoppingList(for recipes: [ChosenRecipe], extras: [String: Int] = [:]) -> [ShoppingItem] {
        var merged: [String: ShoppingItem] = [:]
        for chosen in recipes {
            guard let r = SampleData.recipe(chosen.id) else { continue }
            let factor = chosen.servings / Double(r.servings)
            for ing in r.ingredients {
                let qty = ing.qty * factor
                if var existing = merged[ing.id] {
                    existing.qty += qty
                    existing.cost += qty * ing.unitPrice
                    if !existing.recipes.contains(r.title) { existing.recipes.append(r.title) }
                    merged[ing.id] = existing
                } else {
                    merged[ing.id] = ShoppingItem(name: ing.name, qty: qty, unit: ing.unit, aisle: ing.aisle, cost: qty * ing.unitPrice, recipes: [r.title])
                }
            }
        }
        for p in pantry {
            let id = p.name + "|" + p.unit
            guard var item = merged[id], item.qty > 0 else { continue }
            let unitCost = item.cost / item.qty
            item.qty = max(0, item.qty - p.qty)
            item.cost = item.qty * unitCost
            merged[id] = item.qty > 0.01 ? item : nil
        }
        // Foods someone adds on purpose are for buying, even when there is some at home.
        for (name, packs) in extras {
            guard let food = Foods.named(name) else { continue }
            let id = food.name + "|" + food.unit, qty = food.pack * Double(packs)
            var item = merged[id] ?? ShoppingItem(name: food.name, qty: 0, unit: food.unit, aisle: food.aisle, cost: 0)
            item.qty += qty
            item.cost += qty * food.unitPrice
            item.own = true
            merged[id] = item
        }
        return merged.values.sorted { $0.name < $1.name }
    }

    /// Made from the recipes the person chose and the foods they added.
    var shopping: [ShoppingItem] { shoppingList(for: cart, extras: extras) }
    var listIsEmpty: Bool { cart.isEmpty && extras.isEmpty }
    /// What this week would cost if they cooked every suggestion.
    var planCost: Double { weeklyCost(of: currentWeek) }
    /// Estimated cost of the food eaten on one day.
    func cost(of day: PlanDay) -> Double {
        day.meals.filter { $0.own == nil }.reduce(0) { $0 + (SampleData.recipe($1.recipeID)?.costPerServing ?? 0) * $1.servings }
    }
    func weeklyCost(of days: [PlanDay]) -> Double { shoppingList(for: days).reduce(0) { $0 + $1.cost } }
    var basketCost: Double { shopping.reduce(0) { $0 + $1.cost } }

    // MARK: Water and weight

    private var dayKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: now())
    }
    var waterToday: Int { water[dayKey] ?? 0 }
    func addWater(_ delta: Int) { water[dayKey] = max(0, waterToday + delta) }

    func logWeight(_ kg: Double) {
        weights.append(WeightEntry(date: now(), kg: kg))
        profile.weightKg = kg
    }
}
