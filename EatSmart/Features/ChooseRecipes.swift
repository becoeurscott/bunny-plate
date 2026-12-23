import SwiftUI

/// Pick what you want to cook. The shopping list is made from exactly these recipes.
struct ChooseRecipesSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let ideas = store.weekIdeas
        let ideaIDs = Set(ideas.map(\.id))
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !ideas.isEmpty {
                        HStack {
                            SectionTitle("Ideas from your plan")
                            if ideas.contains(where: { !store.isChosen($0) }) {
                                Button("Choose all") { withAnimation(.snappy) { store.chooseWeekIdeas() } }
                                    .font(.subheadline.weight(.bold)).frame(minHeight: 44)
                            }
                        }
                        ForEach(ideas) { row($0) }
                    }
                    ForEach(MealType.allCases) { meal in
                        let more = store.eligible.filter { $0.meal == meal && !ideaIDs.contains($0.id) }
                        if !more.isEmpty {
                            SectionTitle("More \(meal == .breakfast ? "breakfasts" : meal == .lunch ? "lunches" : meal == .dinner ? "dinners" : "snacks")").padding(.top, 10)
                            ForEach(more) { row($0) }
                        }
                    }
                }
                .padding(16)
            }
            .joyBackground(.mint)
            .navigationTitle("What do you want to cook?")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                Button(store.cart.isEmpty ? "Close" : "Make my list · \(store.cart.count) recipe\(store.cart.count == 1 ? "" : "s") · about \(store.basketCost.money)") { dismiss() }
                    .buttonStyle(.primary)
                    .padding(16)
                    .background(.bar)
            }
        }
    }

    private func row(_ r: Recipe) -> some View {
        let on = store.isChosen(r)
        let servings = on ? store.chosenServings(r) : store.suggestedServings(r)
        return Button { withAnimation(.snappy) { store.choose(r, servings: on ? 0 : servings) } } label: {
            HStack(spacing: 12) {
                FoodTile(emoji: r.emoji, photo: r.id, size: 64)
                VStack(alignment: .leading, spacing: 3) {
                    Text(r.title).font(.system(.headline, design: .rounded)).multilineTextAlignment(.leading)
                    Text("\(store.amountText(r, servings: servings)) · \(r.totalTime) min · about \((r.costPerServing * servings).money)")
                        .font(.caption).opacity(0.75).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: on ? "checkmark.circle.fill" : "plus.circle").font(.title2)
                    .foregroundStyle(on ? Color.brand : Color.ink.opacity(0.45))
            }
            .foregroundStyle(Color.ink)
            .joyCard(on ? r.meal.tint : .white, padding: 10)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// One chosen recipe on the Shopping tab.
struct CookingRow: View {
    @EnvironmentObject private var store: AppStore
    let chosen: ChosenRecipe

    var body: some View {
        if let r = SampleData.recipe(chosen.id) {
            HStack(spacing: 12) {
                FoodTile(emoji: r.emoji, photo: r.id, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(r.title).font(.system(.subheadline, design: .rounded, weight: .bold))
                    Text(store.amountText(r, servings: chosen.servings)).font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Stepper("Servings of \(r.title)", value: Binding(get: { chosen.servings }, set: { store.choose(r, servings: $0) }), in: 0.5...30, step: 0.5)
                    .labelsHidden()
            }
            .swipeActions { Button("Remove", role: .destructive) { store.choose(r, servings: 0) } }
            .accessibilityAction(named: "Remove") { store.choose(r, servings: 0) }
        }
    }
}

/// On a recipe page: put its ingredients on the list, or take them off.
struct ListButton: View {
    @EnvironmentObject private var store: AppStore
    let recipe: Recipe
    let servings: Double

    var body: some View {
        let on = store.isChosen(recipe)
        Button { withAnimation(.snappy) { store.choose(recipe, servings: on ? 0 : servings) } } label: {
            Label(on ? "On your list for \(store.amountText(recipe, servings: store.chosenServings(recipe))). Remove" : "Add ingredients to my list",
                  systemImage: on ? "checkmark" : "cart.badge.plus")
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(Color.ink)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(on ? Color.mint : .white, in: Capsule())
                .overlay(Capsule().stroke(Color.ink.opacity(on ? 0 : 0.2)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
