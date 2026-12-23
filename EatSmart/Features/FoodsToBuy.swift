import SwiftUI

private enum FoodSort: String, CaseIterable, Identifiable {
    case protein = "Most protein in a pack", value = "Most protein for the money", cheap = "Cheapest"
    var id: String { rawValue }
}

/// Everything people can buy, with its protein. A tap puts it on the shopping list.
struct FoodsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var aisle: Aisle?
    @State private var sort: FoodSort = .protein

    private var foods: [Food] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let list = Foods.list.filter { store.suits($0) && (aisle == nil || $0.aisle == aisle) && (q.isEmpty || $0.name.lowercased().contains(q)) }
        switch sort {
        case .protein: return list.sorted { $0.packProtein > $1.packProtein }
        case .value: return list.sorted { $0.proteinPerDollar > $1.proteinPerDollar }
        case .cheap: return list.sorted { $0.price < $1.price }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("You need about \(store.targets.protein) g of protein a day. Tap + to put a food on your list.")
                        .font(.subheadline).opacity(0.75).padding(.horizontal, 16)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FoodChip(text: "Everything", on: aisle == nil) { aisle = nil }
                            ForEach(Aisle.allCases) { a in FoodChip(text: a.emoji + " " + a.label, on: aisle == a) { aisle = a } }
                        }
                        .padding(.horizontal, 16)
                    }
                    VStack(spacing: 10) {
                        ForEach(foods) { FoodRow(food: $0) }
                        if foods.isEmpty {
                            ContentUnavailableView("No foods found", systemImage: "magnifyingglass", description: Text("Try another word. Foods that don't fit your diet or allergies are left out."))
                        }
                    }
                    .padding(.horizontal, 16)
                    Text(Foods.source + "\n" + SampleData.pricesNote).font(.caption).foregroundStyle(.secondary).padding(.horizontal, 20).padding(.top, 6)
                }
                .foregroundStyle(Color.ink)
                .padding(.vertical, 12)
            }
            .joyBackground(.peach)
            .navigationTitle("Foods to buy")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Chicken, eggs, tofu…")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("Sort by", selection: $sort) { ForEach(FoodSort.allCases) { Text($0.rawValue).tag($0) } }
                    } label: { Label("Sort", systemImage: "arrow.up.arrow.down") }
                }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .safeAreaInset(edge: .bottom) {
                if !store.extras.isEmpty {
                    NavigationLink("See recipes with these foods") { FoodRecipesView() }
                        .buttonStyle(.primary).padding(16).background(.bar)
                }
            }
        }
    }
}

private struct FoodChip: View {
    let text: String
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(.subheadline.weight(.semibold)).padding(.horizontal, 14).frame(minHeight: 44)
                .foregroundStyle(on ? .white : Color.ink)
                .background(on ? Color.ink : .white, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

private struct FoodRow: View {
    @EnvironmentObject private var store: AppStore
    let food: Food

    var body: some View {
        let packs = store.extras[food.name] ?? 0
        HStack(spacing: 12) {
            Text(food.emoji).font(.system(size: 30)).frame(width: 52, height: 52)
                .background(food.aisle.tint, in: RoundedRectangle(cornerRadius: 16, style: .continuous)).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(food.name).font(.system(.headline, design: .rounded))
                Text("\(food.packProtein.rounded().clean) g protein").font(.subheadline.weight(.bold)).foregroundStyle(Color.brandDark)
                Text("in \(store.profile.unit.shopAmount(food.pack, food.unit)) · about \(food.price.money)").font(.caption).opacity(0.7)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            PackPicker(name: food.name, packs: packs) { store.setPacks(food, $0) }
        }
        .joyCard(.white, padding: 10)
    }
}

/// A plus, or minus, number and plus once there is one.
struct PackPicker: View {
    let name: String
    let packs: Int
    let set: (Int) -> Void
    var body: some View {
        HStack(spacing: 0) {
            if packs > 0 {
                button("minus.circle", "One less \(name)") { set(packs - 1) }
                Text("\(packs)").font(.system(.headline, design: .rounded)).monospacedDigit().frame(minWidth: 18).accessibilityLabel("\(packs) on your list")
            }
            button(packs > 0 ? "plus.circle.fill" : "plus.circle", "Add \(name)") { set(packs + 1) }
        }
    }
    private func button(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy) { action() } } label: {
            Image(systemName: symbol).font(.title2).foregroundStyle(Color.brand).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }
}

/// Recipes made from the foods someone has or is buying.
struct FoodRecipesView: View {
    @EnvironmentObject private var store: AppStore
    /// Nil until the person changes the choice: then it is what they have and what they are buying.
    @State private var picked: Set<String>?

    var body: some View {
        let have = Set(store.extras.keys).union(store.pantry.map(\.name))
        let names = picked ?? have
        let found = store.recipes(using: names)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Tap the foods you have. The recipes you're closest to being able to make come first.").font(.subheadline).opacity(0.75).padding(.horizontal, 16)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Foods.list.filter(store.suits).sorted { have.contains($0.name) && !have.contains($1.name) }) { f in
                            FoodChip(text: f.emoji + " " + f.name, on: names.contains(f.name)) { withAnimation(.snappy) { picked = names.symmetricDifference([f.name]) } }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                VStack(spacing: 10) {
                    ForEach(found, id: \.recipe.id) { item in
                        NavigationLink { RecipeDetailView(recipe: item.recipe) } label: { row(item.recipe, missing: item.missing) }.buttonStyle(.plain)
                    }
                    if found.isEmpty {
                        ContentUnavailableView(names.isEmpty ? "Pick a food" : "No recipes yet", systemImage: "fork.knife",
                                               description: Text(names.isEmpty ? "Your recipes show up here." : "None of your recipes use these foods. Try adding another one."))
                    }
                }
                .padding(.horizontal, 16)
            }
            .foregroundStyle(Color.ink)
            .padding(.vertical, 12)
        }
        .joyBackground(.butter)
        .navigationTitle("Cook with what you buy")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ r: Recipe, missing: [String]) -> some View {
        HStack(spacing: 12) {
            FoodTile(emoji: r.emoji, photo: r.id, size: 72)
            VStack(alignment: .leading, spacing: 3) {
                Text(r.title).font(.system(.headline, design: .rounded)).multilineTextAlignment(.leading)
                Text("\(r.protein) g protein · \(r.totalTime) min").font(.subheadline.weight(.bold)).foregroundStyle(Color.brandDark)
                Text(missing.isEmpty ? "You have everything" : "Also needs: " + missing.map { $0.lowercased() }.joined(separator: ", "))
                    .font(.caption).opacity(0.7).multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.subheadline.weight(.bold)).opacity(0.4)
        }
        .joyCard(.white, padding: 10)
    }
}
