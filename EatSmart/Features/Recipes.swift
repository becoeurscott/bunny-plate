import SwiftUI

enum RecipeSort: String, CaseIterable, Identifiable {
    case goal = "Best for your goal", protein = "Most protein", cost = "Cheapest", time = "Fastest"
    var id: String { rawValue }
}

struct RecipesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var query = ""
    @State private var meal: MealType?
    @State private var sort: RecipeSort = .goal
    @State private var favoritesOnly = false
    @State private var forMeOnly = true
    @Namespace private var cards

    private var results: [Recipe] {
        var list = forMeOnly ? store.eligible : SampleData.recipes
        if let meal { list = list.filter { $0.meal == meal } }
        if favoritesOnly { list = list.filter { store.favorites.contains($0.id) } }
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if !q.isEmpty {
            list = list.filter { r in
                r.title.lowercased().contains(q) || r.ingredients.contains { $0.name.lowercased().contains(q) }
            }
        }
        switch sort {
        case .goal: list.sort { ProgramEngine.fit($0, for: store.profile) > ProgramEngine.fit($1, for: store.profile) }
        case .protein: list.sort { $0.protein > $1.protein }
        case .cost: list.sort { $0.costPerServing < $1.costPerServing }
        case .time: list.sort { $0.totalTime < $1.totalTime }
        }
        return list
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip("All", on: meal == nil) { meal = nil }
                            ForEach(MealType.allCases) { m in
                                filterChip(m.label, on: meal == m) { meal = m }
                            }
                            filterChip("Favorites", symbol: "heart.fill", on: favoritesOnly) { favoritesOnly.toggle() }
                        }
                        .padding(.horizontal, 16)
                    }

                    if results.isEmpty {
                        ContentUnavailableView {
                            Label("No recipes found", systemImage: "magnifyingglass")
                        } description: {
                            Text(favoritesOnly ? "Tap the heart on a recipe to save it here." : "Try a different search or filter.")
                        }
                        .padding(.top, 40)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                            ForEach(results) { r in
                                NavigationLink(value: r) { RecipeCard(recipe: r) }
                                    .buttonStyle(.plain)
                                    .growsIntoPage(r, in: cards)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 12)
            }
            .joyBackground(.butter)
            .navigationTitle("Recipes")
            .searchable(text: $query, prompt: "Recipe or ingredient")
            .navigationDestination(for: Recipe.self) { RecipeDetailView(recipe: $0).grownFromCard($0, in: cards) }
            .toolbar {
                Menu {
                    Picker("Sort by", selection: $sort) {
                        ForEach(RecipeSort.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Toggle("Only recipes that fit my diet", isOn: $forMeOnly)
                } label: {
                    Label("Sort and filter", systemImage: "line.3.horizontal.decrease.circle")
                }
            }
        }
    }

    private func filterChip(_ text: String, symbol: String? = nil, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let symbol { Image(systemName: symbol) }
                Text(text)
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .frame(minHeight: 38)
            .foregroundStyle(on ? .white : Color.ink)
            .background(on ? Color.ink : .white, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct RecipeCard: View {
    @EnvironmentObject private var store: AppStore
    let recipe: Recipe

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Color.clear
                .aspectRatio(1.15, contentMode: .fit)
                .overlay {
                    if let image = UIImage(named: "food-" + recipe.id) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Text(recipe.emoji).font(.system(size: 64))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    if store.favorites.contains(recipe.id) {
                        Image(systemName: "heart.fill").font(.subheadline).foregroundStyle(Color.danger)
                            .padding(8).background(.white, in: Circle()).padding(8)
                            .accessibilityLabel("Favorite")
                    }
                }
            Text(recipe.title)
                .font(.system(.headline, design: .rounded, weight: .bold))
                .multilineTextAlignment(.leading)
                .lineLimit(2, reservesSpace: true)
            Text("\(recipe.kcal) kcal · \(recipe.protein) g protein")
                .font(.caption).opacity(0.75).lineLimit(1).minimumScaleFactor(0.8)
            HStack(spacing: 6) {
                Chip(text: "\(recipe.totalTime) min")
                Chip(text: recipe.costPerServing.money)
            }
        }
        .foregroundStyle(Color.ink)
        .joyCard(recipe.meal.tint, padding: 10)
        .accessibilityElement(children: .combine)
    }
}

struct RecipeDetailView: View {
    @EnvironmentObject private var store: AppStore
    let recipe: Recipe
    @State var servings: Double = 1
    @State private var have: Set<String> = []
    @State private var cooking = false
    @State private var addedTo: String?

    private var isFavorite: Bool { store.favorites.contains(recipe.id) }

    var body: some View {
        if let title = DishLook.title(recipe) {
            DishPage(recipe: recipe, title: title, servings: $servings)
        } else {
            standardPage
        }
    }

    private var standardPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Group {
                    if let image = UIImage(named: "food-" + recipe.id) {
                        Color.clear
                            .overlay { Image(uiImage: image).resizable().scaledToFill() }
                    } else {
                        Text(recipe.emoji).font(.system(size: 110)).frame(maxWidth: .infinity, maxHeight: .infinity).background(.background)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 260)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 8) {
                    Text(recipe.title).font(.system(.title, design: .rounded, weight: .heavy))
                    Text(recipe.blurb).foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        Chip(text: "Prep \(recipe.prep) min", symbol: "clock")
                        Chip(text: "Cook \(recipe.cook) min", symbol: "flame")
                        Chip(text: recipe.difficulty.label, symbol: "chart.bar")
                    }
                }

                HStack(spacing: 8) {
                    StatTile(value: "\(Int(Double(recipe.kcal) * servings))", label: "kcal", tint: .peach)
                    StatTile(value: "\(Int(Double(recipe.protein) * servings)) g", label: "Protein", tint: .mint)
                    StatTile(value: "\(Int(Double(recipe.carbs) * servings)) g", label: "Carbs", tint: .lilac)
                    StatTile(value: "\(Int(Double(recipe.fat) * servings)) g", label: "Fat", tint: .butter)
                }

                Card {
                    Stepper(value: $servings, in: 0.5...30, step: 0.5) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Servings").font(.subheadline).foregroundStyle(.secondary)
                            Text(servings.clean).font(.title3.weight(.bold))
                        }
                    }
                }

                SectionTitle("Ingredients")
                Card {
                    VStack(spacing: 0) {
                        ForEach(recipe.ingredients) { ing in
                            let on = have.contains(ing.id)
                            Button {
                                if on { have.remove(ing.id) } else { have.insert(ing.id) }
                            } label: {
                                HStack {
                                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(on ? Color.brand : Color.secondary.opacity(0.4))
                                    Text(ing.name).strikethrough(on)
                                    Spacer()
                                    Text(store.profile.unit.recipeAmount(ing.qty * servings / Double(recipe.servings), ing.unit, of: ing.name))
                                        .foregroundStyle(.secondary).monospacedDigit()
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Text("About \((recipe.costPerServing * servings).money) for \(servings.clean) serving\(servings == 1 ? "" : "s") · \(SampleData.pricesNote)")
                    .font(.caption).foregroundStyle(.secondary)

                ListButton(recipe: recipe, servings: servings)

                SectionTitle("Method")
                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(Array(recipe.steps.enumerated()), id: \.offset) { n, step in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(n + 1)").font(.subheadline.weight(.bold)).frame(width: 26, height: 26)
                                    .background(recipe.meal.tint, in: Circle())
                                Text(step.text)
                            }
                        }
                    }
                }

                SectionTitle("Storage")
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(recipe.storage, systemImage: "refrigerator")
                        Label(recipe.reheat, systemImage: "microwave")
                        if !recipe.allergens.isEmpty {
                            Label("Contains: " + recipe.allergens.map(\.label).joined(separator: ", "), systemImage: "exclamationmark.triangle")
                                .foregroundStyle(Color.warning)
                        }
                    }
                    .font(.subheadline)
                }
            }
            .padding(16)
            .padding(.bottom, 90)
        }
        .joyBackground(recipe.meal.tint)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: "\(recipe.title): \(recipe.kcal) kcal, \(recipe.protein) g protein per serving. From Bunny Plate.") {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                Button {
                    store.toggleFavorite(recipe.id)
                } label: {
                    Label(isFavorite ? "Remove favorite" : "Add favorite", systemImage: isFavorite ? "heart.fill" : "heart")
                }
                .tint(isFavorite ? .danger : .brand)
            }
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 10) {
                Menu {
                    let open = store.currentWeek.filter { $0.id >= store.todayIndex }
                    if open.isEmpty {
                        Text("Generate a plan first")
                    }
                    ForEach(open) { day in
                        Button(day.date.formatted(.dateTime.weekday(.wide).day())) {
                            store.add(recipe, toDay: day.id)
                            addedTo = day.date.formatted(.dateTime.weekday(.wide))
                        }
                    }
                } label: {
                    Label("Add to plan", systemImage: "calendar.badge.plus")
                }
                .buttonStyle(.secondary)

                Button { cooking = true } label: { Label("Start cooking", systemImage: "play.fill") }
                    .buttonStyle(.primary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.bar)
        }
        .fullScreenCover(isPresented: $cooking) { CookingModeView(recipe: recipe) }
        .alert("Added to \(addedTo ?? "")", isPresented: Binding(get: { addedTo != nil }, set: { if !$0 { addedTo = nil } })) {
            Button("OK") {}
        } message: {
            Text("Its ingredients are now on your shopping list.")
        }
    }
}

/// Full-screen cooking: one instruction at a time, with a timer where a step needs one.
struct CookingModeView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    @State private var index = 0
    @State private var remaining = 0
    @State private var running = false
    @State private var finished = false
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var step: RecipeStep { recipe.steps[index] }
    private var isLast: Bool { index == recipe.steps.count - 1 }

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44).background(.background, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close cooking mode")
                Spacer()
                Text("Step \(index + 1) of \(recipe.steps.count)").font(.headline)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            ProgressView(value: Double(index + 1), total: Double(recipe.steps.count)).tint(.carrot)

            Spacer(minLength: 0)

            if finished {
                SproutView(size: 220, greet: .celebrate)
                Text("Nicely done!").font(.system(.largeTitle, design: .rounded, weight: .heavy))
                Text("\(recipe.title) is ready. \(recipe.storage)")
                    .multilineTextAlignment(.center).foregroundStyle(.secondary)
            } else {
                CookAnimationView(action: step.action ?? .cook)
                Text(step.text)
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)

                if step.seconds != nil {
                    VStack(spacing: 12) {
                        Text(String(format: "%d:%02d", remaining / 60, remaining % 60))
                            .font(.system(size: 64, weight: .heavy, design: .rounded)).monospacedDigit()
                            .foregroundStyle(remaining == 0 ? Color.brand : Color.ink)
                            .accessibilityLabel("Timer, \(remaining / 60) minutes \(remaining % 60) seconds")
                        HStack(spacing: 12) {
                            Button(running ? "Pause" : (remaining == 0 ? "Done" : "Start timer")) { running.toggle() }
                                .buttonStyle(.borderedProminent).disabled(remaining == 0)
                            Button("Reset") { resetTimer() }.buttonStyle(.bordered)
                        }
                        .controlSize(.large)
                    }
                }
            }

            Spacer(minLength: 0)

            if finished {
                Button("Finish") { store.finishedCooking(); dismiss() }.buttonStyle(.primary)
            } else {
                HStack(spacing: 10) {
                    Button("Previous") { index -= 1 }.buttonStyle(.secondary).disabled(index == 0).opacity(index == 0 ? 0.4 : 1)
                    Button(isLast ? "Finish cooking" : "Next step") {
                        if isLast {
                            finished = true
                            store.cooked += 1
                            store.react(.celebrate)
                        } else {
                            index += 1
                        }
                    }
                    .buttonStyle(.primary)
                }
            }
        }
        .padding(20)
        .joyBackground(recipe.meal.tint)
        .onAppear {
            resetTimer()
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: index) { resetTimer() }
        .onReceive(tick) { _ in
            guard running, remaining > 0 else { return }
            remaining -= 1
            if remaining == 0 {
                running = false
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
    }

    private func resetTimer() {
        running = false
        remaining = step.seconds ?? 0
    }
}
