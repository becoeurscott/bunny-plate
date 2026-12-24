import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: AppStore

    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case ..<12: "Good morning"
        case ..<18: "Good afternoon"
        default: "Good evening"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header.padding(.horizontal, 16)

                    if let day = store.today {
                        HomeHero(day: day).padding(.horizontal, 16)
                    }
                    if store.profile.persona == nil { PersonaPrompt().padding(.horizontal, 16) }

                    if store.today != nil { GoalCard().padding(.horizontal, 16) }

                    HomeSlider()

                    VStack(spacing: 14) {
                        if let day = store.today {
                            SectionTitle(mealsTitle).padding(.top, 6)
                            ForEach(day.meals) { MealRow(meal: $0) }
                        } else {
                            Card {
                                ContentUnavailableView {
                                    if store.programFinished {
                                        VStack(spacing: 8) {
                                            SproutClipView(.trophy, size: 190)
                                                .padding(.vertical, -14)
                                                .accessibilityHidden(true)
                                            Text("You finished your plan!").font(.system(.title2, design: .rounded, weight: .heavy))
                                        }
                                    } else {
                                        Label("No plan yet", systemImage: "calendar.badge.plus")
                                    }
                                } description: {
                                    Text("Build a week of meals that fits your goal and budget.")
                                } actions: {
                                    Button(store.programFinished ? "Start a new plan" : "Create my plan") { store.generatePlan() }.buttonStyle(.borderedProminent)
                                }
                            }
                        }
                        extras
                        LearnCard()
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.vertical, 12)
            }
            .joyBackground(store.profile.persona?.tint ?? .peach)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var mealsTitle: String {
        switch store.profile.persona {
        case .solo: "Today, step by step"
        case .busy: "Today in \(minutesToday) minutes"
        case .saver: "Today's low-cost meals"
        case .athlete: "Today's fuel plan"
        case .foodie: "Today's menu"
        case nil: "Today's meals"
        }
    }

    private var minutesToday: Int {
        store.today?.meals.filter { $0.own == nil }.compactMap { SampleData.recipe($0.recipeID)?.totalTime }.reduce(0, +) ?? 0
    }

    /// What follows the meals, most useful first for each person. Nothing repeats the main card.
    @ViewBuilder
    private var extras: some View {
        let treats = store.programDays > 0 && !store.programFinished
        switch store.profile.persona {
        case .solo, .busy:
            if treats { TreatCard() }
            WaterCard()
            progressLink
        case .saver:
            if treats { TreatCard() }
            progressLink
            WaterCard()
        case .athlete:
            progressLink
            WaterCard()
            if treats { TreatCard() }
            BudgetCard()
        case .foodie:
            FreshIdeas()
            if treats { TreatCard() }
            BudgetCard()
            WaterCard()
            progressLink
        case nil:
            if treats { TreatCard() }
            WaterCard()
            BudgetCard()
            progressLink
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(greeting),").font(.title3.weight(.medium)).foregroundStyle(Color.ink.opacity(0.7))
                Text("\(store.profile.name)!")
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(nudge).font(.subheadline).foregroundStyle(Color.ink.opacity(0.7))
            }
            Spacer(minLength: 0)
            SproutView(size: 150) { store.playWithSprout() }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Play with Sprout")
        }
    }

    private var progressLink: some View {
        NavigationLink {
            ProgressScreen()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "trophy.fill").font(.title2).foregroundStyle(Color.carrot)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your progress").font(.system(.headline, design: .rounded))
                    Text("\(store.cooked) recipe\(store.cooked == 1 ? "" : "s") cooked so far")
                        .font(.subheadline).foregroundStyle(Color.ink.opacity(0.7))
                }
                Spacer()
                Image(systemName: "chevron.right").font(.subheadline.weight(.bold))
            }
            .foregroundStyle(Color.ink)
            .joyCard(.butter)
        }
        .buttonStyle(.plain)
    }

    private var nudge: String {
        guard let day = store.today else { return store.programFinished ? "What a run. Nice work!" : "Let's build your first plan." }
        let count = "Day \(store.todayIndex + 1) of \(store.programDays) · "
        let left = day.meals.filter { !$0.done }.count
        switch left {
        case 0: return count + "all done, nice!"
        case day.meals.count: return count + "\(left) meal ideas"
        default: return count + "\(left) to go"
        }
    }
}

// MARK: Auto slider

/// Slides forward every few seconds. A swipe restarts the wait; the pause button, VoiceOver and Reduce Motion stop it.
struct HomeSlider: View {
    private enum Slide: Int, CaseIterable, Identifiable {
        case batch, nextMeal, idea, shopping, training
        var id: Int { rawValue }
    }

    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scenePhase
    @State private var current: Int? = 0
    @State private var paused = false

    private var autoPlays: Bool { !paused && !reduceMotion && !voiceOver && scenePhase == .active }

    private var nextMeal: Recipe? {
        store.today?.meals.first { !$0.done }.flatMap { SampleData.recipe($0.recipeID) }
    }

    /// A different suggestion each day, from recipes that fit this person.
    private var idea: Recipe? {
        let planned = Set(store.today?.meals.map(\.recipeID) ?? [])
        // Only ideas that suit this person: a quick one for someone with no time, an easy one for a beginner.
        let pool = store.eligible.filter { !planned.contains($0.id) }
            .sorted { ProgramEngine.fit($0, for: store.profile) > ProgramEngine.fit($1, for: store.profile) }.prefix(5)
        guard !pool.isEmpty else { return nil }
        return pool[Calendar.current.component(.day, from: Date()) % pool.count]
    }

    private var slides: [Slide] {
        Slide.allCases.filter {
            switch $0 {
            // Leave out whatever the main card above already shows.
            case .batch: store.profile.persona != .solo && store.batch.contains { !store.isCooked($0) }
            case .nextMeal: nextMeal != nil && ![.solo, .busy, .foodie].contains(store.profile.persona)
            case .idea: idea != nil
            case .shopping: store.profile.persona != .saver
            case .training: true
            }
        }
    }

    var body: some View {
        let slides = self.slides
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(slides.enumerated()), id: \.offset) { index, slide in
                        view(for: slide)
                            .containerRelativeFrame(.horizontal)
                            .id(index)
                            .scrollTransition { content, phase in
                                content.scaleEffect(phase.isIdentity ? 1 : 0.94)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $current)
            .frame(height: 190)

            HStack(spacing: 7) {
                ForEach(slides.indices, id: \.self) { i in
                    Capsule()
                        .fill(i == (current ?? 0) ? Color.carrot : Color.ink.opacity(0.18))
                        .frame(width: i == (current ?? 0) ? 22 : 7, height: 7)
                }
                if !reduceMotion && !voiceOver {
                    Button { paused.toggle() } label: {
                        Image(systemName: paused ? "play.fill" : "pause.fill")
                            .font(.caption)
                            .foregroundStyle(Color.ink.opacity(0.6))
                            .frame(width: 44, height: 28)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(paused ? "Play slides" : "Pause slides")
                }
            }
            .animation(.snappy, value: current)
        }
        .task(id: "\(current ?? 0)-\(autoPlays)-\(slides.count)") {
            guard autoPlays, slides.count > 1 else { return }
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation(.smooth(duration: 0.7)) { current = ((current ?? 0) + 1) % slides.count }
        }
    }

    @ViewBuilder
    private func view(for slide: Slide) -> some View {
        switch slide {
        case .batch:
            let left = store.batch.filter { !store.isCooked($0) }.count
            Button { store.tab = .plan } label: {
                slideBody(tag: "COOK ONCE", title: left == 1 ? "One easy dish left to cook" : "\(left) easy dishes for your whole week",
                          cta: "Let's do it", color: Color(hex: 0xFFB56B)) {
                    SproutClipView(.cooking, size: 165)
                }
            }
            .buttonStyle(.plain)
        case .nextMeal:
            if let r = nextMeal { recipeSlide(r, tag: "NEXT UP", cta: "Let's cook", color: .carrot) }
        case .idea:
            if let r = idea { recipeSlide(r, tag: "TRY SOMETHING NEW", cta: "See recipe", color: Color(hex: 0xB3ACF5)) }
        case .shopping:
            Button { store.tab = .shopping } label: {
                slideBody(tag: "SHOPPING", title: store.listIsEmpty ? "What will you cook this week?" : "\(store.shopping.count) things on your list",
                          cta: store.listIsEmpty ? "Choose recipes" : "Open list", color: Color(hex: 0x8FD6A8)) {
                    SproutClipView(.shopping, size: 165)
                }
            }
            .buttonStyle(.plain)
        case .training:
            NavigationLink { ProgressScreen() } label: {
                slideBody(tag: "GET STRONGER", title: "Small wins add up!",
                          cta: "See progress", color: .amber) {
                    SproutClipView(.training, size: 165)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func recipeSlide(_ r: Recipe, tag: String, cta: String, color: Color) -> some View {
        NavigationLink { RecipeDetailView(recipe: r) } label: {
            slideBody(tag: tag, title: r.title, cta: cta, color: color) {
                FoodTile(emoji: r.emoji, photo: r.id, size: 138)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(.white, lineWidth: 5))
                    .rotationEffect(.degrees(4))
                    .padding(.trailing, 14)
            }
        }
        .buttonStyle(.plain)
    }

    private func slideBody<Art: View>(tag: String, title: String, cta: String, color: Color,
                                      @ViewBuilder art: () -> Art) -> some View {
        HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 8) {
                Text(tag).font(.caption.weight(.heavy)).opacity(0.75)
                Text(title)
                    .font(.system(.title2, design: .rounded, weight: .heavy))
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Text(cta)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Color.ink, in: Capsule())
            }
            .foregroundStyle(Color.ink)
            .padding(.vertical, 20)
            .padding(.leading, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            art()
        }
        .frame(height: 190)
        .background {
            ZStack {
                color
                Circle().fill(.white.opacity(0.28)).frame(width: 230).offset(x: 120, y: 30)
                Circle().fill(.white.opacity(0.22)).frame(width: 70).offset(x: -10, y: -85)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
    }
}

// MARK: Cards

struct TodayCard: View {
    @EnvironmentObject private var store: AppStore
    let day: PlanDay

    var body: some View {
        let t = store.targets
        let eaten = store.macros(day, doneOnly: true)
        let remaining = max(0, Double(t.calories) - eaten.kcal)
        Card(padding: 18) {
            VStack(spacing: 18) {
                HStack(spacing: 20) {
                    ZStack {
                        Ring(progress: eaten.kcal / Double(max(t.calories, 1)), color: .carrot, lineWidth: 14)
                        VStack(spacing: 0) {
                            Text("\(Int(remaining))").font(.system(.title, design: .rounded, weight: .heavy)).monospacedDigit()
                            Text(store.profile.goal == .muscle ? "kcal to eat" : "kcal left").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(7)
                    .frame(width: 132, height: 132)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(Int(remaining)) calories left of \(t.calories)")

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Today's fuel").font(.system(.title3, design: .rounded, weight: .bold))
                        Text("\(Int(eaten.kcal)) of \(t.calories) kcal eaten").font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                if store.profile.showsMacros { HStack(spacing: 10) {
                    MacroTile(label: "Protein", value: eaten.protein, target: t.protein, color: .brand, tint: .mint)
                    MacroTile(label: "Carbs", value: eaten.carbs, target: t.carbs, color: .lavender, tint: .lilac)
                    MacroTile(label: "Fat", value: eaten.fat, target: t.fat, color: .carrot, tint: .butter)
                } }
            }
        }
    }
}

struct MealRow: View {
    @EnvironmentObject private var store: AppStore
    let meal: PlannedMeal

    private func facts(_ r: Recipe) -> String {
        if meal.own == nil && store.isCooked(meal, day: store.todayIndex) { return "Box ready. Just heat it up." }
        guard store.profile.showsMacros else { 
            if meal.own != nil { return "Your choice" }
            if store.profile.persona == .saver { return "About \((r.costPerServing * meal.servings).money) · \(r.totalTime) min" }
            if r.nightBefore { return "\(r.totalTime) min, the night before" }
            return r.cook == 0 ? "\(r.totalTime) min · no cooking" : "\(r.totalTime) min · \(r.steps.count) steps"
         }
        return "\(Int(store.macros(meal).kcal)) kcal · \(Int(store.macros(meal).protein)) g protein"
    }

    var body: some View {
        if let r = SampleData.recipe(meal.recipeID) {
            HStack(spacing: 8) {
                NavigationLink {
                    RecipeDetailView(recipe: r, servings: meal.servings)
                } label: {
                    HStack(spacing: 14) {
                        FoodTile(emoji: r.emoji, photo: r.id, size: 84)
                        VStack(alignment: .leading, spacing: 4) {
                            Label(meal.meal.label, systemImage: meal.meal.symbol).font(.caption.weight(.bold)).opacity(0.75)
                            Text(meal.own?.name ?? r.title).font(.system(.headline, design: .rounded)).multilineTextAlignment(.leading).strikethrough(meal.done)
                            Text(facts(r))
                                .font(.caption).opacity(0.75)
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.bouncy) { store.toggleDone(meal) }
                } label: {
                    Image(systemName: meal.done ? "checkmark" : "circle")
                        .font(.system(size: meal.done ? 17 : 1, weight: .heavy))
                        .foregroundStyle(meal.done ? .white : .clear)
                        .frame(width: 36, height: 36)
                        .background(meal.done ? Color.brand : .white, in: Circle())
                        .overlay(Circle().stroke(meal.done ? .clear : Color.ink.opacity(0.35), lineWidth: 2))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.success, trigger: meal.done) { _, done in done }
                .accessibilityLabel(meal.done ? "Mark \(r.title) as not eaten" : "Mark \(r.title) as eaten")
            }
            .foregroundStyle(Color.ink)
            .joyCard(meal.meal.tint, padding: 12)
        }
    }
}

struct WaterCard: View {
    @EnvironmentObject private var store: AppStore
    private let goal = 8

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Water").font(.system(.headline, design: .rounded))
                Spacer()
                Text("\(store.waterToday) of \(goal) glasses").font(.subheadline).opacity(0.75)
            }
            HStack(spacing: 0) {
                ForEach(1...goal, id: \.self) { n in
                    let full = n <= store.waterToday
                    Button {
                        // Tapping the last full drop empties it.
                        withAnimation(.bouncy) { store.addWater((n == store.waterToday ? n - 1 : n) - store.waterToday) }
                    } label: {
                        Image(systemName: full ? "drop.fill" : "drop")
                            .font(.title2)
                            .foregroundStyle(Color(hex: 0x1F7FD1).opacity(full ? 1 : 0.5))
                            .scaleEffect(full ? 1.1 : 1)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Glass \(n)")
                    .accessibilityAddTraits(full ? .isSelected : [])
                }
            }
        }
        .foregroundStyle(Color.ink)
        .joyCard(.sky)
    }
}

struct BudgetCard: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let cost = store.basketCost
        let budget = store.profile.weeklyBudget
        let over = cost > budget
        Button { store.tab = .shopping } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Grocery budget", systemImage: "cart.fill").font(.system(.headline, design: .rounded))
                    Spacer()
                    Text(over ? "\((cost - budget).money) over" : "\((budget - cost).money) left")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(over ? Color(hex: 0xB3322E) : Color.brandDark)
                }
                ProgressView(value: min(cost, budget), total: max(budget, 1)).tint(over ? Color.danger : Color.brand)
                Text(store.listIsEmpty ? "Choose what you'll cook to see the cost." : "Your list costs about \(cost.money) of \(budget.money)").font(.caption).opacity(0.75)
            }
            .foregroundStyle(Color.ink)
            .joyCard(.mint)
        }
        .buttonStyle(.plain)
    }
}

struct ProgressScreen: View {
    @EnvironmentObject private var store: AppStore
    @State private var weight = 0.0
    @FocusState private var typing: Bool
    private var unit: Units { store.profile.unit }

    var body: some View {
        List {
            Section {
                SproutClipView(.training, size: 150)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
            if let ahead = NutritionEngine.projection(for: store.profile) {
                Section {
                    ProjectionCard(projection: ahead, unit: unit, from: store.date(ofDay: store.todayIndex))
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
            }
            Section("Log today's weight") {
                Stepper(value: $weight, in: unit.weightRange, step: unit == .us ? 0.5 : 0.1) {
                    HStack(spacing: 6) {
                        TextField("Weight", value: $weight, format: .number.precision(.fractionLength(0...1)))
                            .keyboardType(.decimalPad).focused($typing)
                            .font(.title3.weight(.semibold)).monospacedDigit().frame(width: 70)
                        Text(unit.weightUnit).foregroundStyle(.secondary)
                    }
                }
                Button("Save weight") {
                    typing = false
                    // Let the field hand over what was typed first.
                    DispatchQueue.main.async { if unit.weightRange.contains(weight) { store.logWeight(unit.toKg(weight)) } }
                }
            }
            Section {
                if store.weights.isEmpty {
                    Text("No entries yet. Weigh in once or twice a week and watch the trend, not single days.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.weights.reversed()) { entry in
                        HStack {
                            Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                            Spacer()
                            Text(unit.weight(entry.kg)).monospacedDigit().foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("Weight history")
            }
            Section("This week") {
                let meals = store.currentWeek.flatMap(\.meals)
                LabeledContent("Meals completed", value: "\(meals.filter(\.done).count) of \(meals.count)")
                LabeledContent("Recipes cooked", value: "\(store.cooked)")
            }
        }
        .scrollContentBackground(.hidden)
        .joyBackground(.butter)
        .navigationTitle("Progress")
        .onAppear { weight = unit.fromKg(store.profile.weightKg) }
    }
}
