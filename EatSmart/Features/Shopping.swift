import SwiftUI

struct ShoppingView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showPantry = false
    @State private var choosing = false
    @State private var foods = false
    @State private var receipt = false
    @State private var cooking = false
    @State private var findingStore = false

    var body: some View {
        NavigationStack {
            let items = store.shopping
            List {
                Section {
                    SproutClipView(.shopping, size: 140)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
                .listSectionSpacing(0)

                Section {
                    HStack(spacing: 10) {
                        ShopButton(emoji: "🛒", title: "Foods to buy", color: .peach) { foods = true }
                        ShopButton(emoji: "🍳", title: "Cook with what I have", color: .butter) { cooking = true }
                        ShopButton(emoji: "🧾", title: "Scan a receipt", color: .sky) { receipt = true }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                Section { MyStoreRow { findingStore = true } }

                if store.listIsEmpty {
                    Section {
                        VStack(spacing: 12) {
                            Text("What do you want to cook?").font(.system(.title2, design: .rounded, weight: .heavy)).multilineTextAlignment(.center)
                            Text("Choose your recipes and your list fills up with exactly those ingredients.")
                                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                            Button("Choose recipes") { choosing = true }.buttonStyle(.primary)
                            if !store.weekIdeas.isEmpty {
                                Button("Use all this week's ideas · about \(store.planCost.money)") { withAnimation { store.chooseWeekIdeas() } }
                                    .buttonStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }
                } else {
                    Section {
                        ForEach(store.cart) { CookingRow(chosen: $0) }
                        Button { choosing = true } label: { Label("Choose recipes", systemImage: "plus.circle.fill").font(.headline) }
                    } header: {
                        if !store.cart.isEmpty { header("🍳", "You're cooking", "\(store.cart.count) recipe\(store.cart.count == 1 ? "" : "s")") }
                    }
                    Section { BudgetSummary(items: items) }
                    if items.isEmpty {
                        Section { Label("You have everything in your pantry already.", systemImage: "checkmark.seal.fill").foregroundStyle(Color.brand) }
                    }
                    ForEach(Aisle.allCases) { aisle in
                        let group = items.filter { $0.aisle == aisle }
                        if !group.isEmpty {
                            Section {
                                ForEach(group) { item in
                                    ShoppingRow(item: item)
                                        .listRowBackground(aisle.tint)
                                        .listRowSeparatorTint(Color.ink.opacity(0.1))
                                }
                            } header: {
                                header(aisle.emoji, aisle.label, group.reduce(0) { $0 + $1.cost }.money)
                            }
                        }
                    }
                    Section {
                        if !items.isEmpty && store.checked.count >= items.count {
                            Label("All done. Shopping complete!", systemImage: "checkmark.seal.fill").foregroundStyle(Color.brand)
                        }
                    } footer: {
                        Text(SampleData.pricesNote)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .joyBackground(.mint)
            .navigationTitle("Shopping")
            .toolbar {
                Button { showPantry = true } label: { Label("Pantry", systemImage: "cabinet") }
            }
            .sheet(isPresented: $showPantry) { PantrySheet() }
            .sheet(isPresented: $choosing) { ChooseRecipesSheet() }
            .sheet(isPresented: $foods) { FoodsView() }
            .sheet(isPresented: $findingStore) { StorePickerSheet() }
            .sheet(isPresented: $receipt) { ReceiptView() }
            .sheet(isPresented: $cooking) {
                NavigationStack {
                    FoodRecipesView().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { cooking = false } } }
                }
            }
        }
    }

    private func header(_ emoji: String, _ title: String, _ detail: String) -> some View {
        HStack {
            Text(emoji).accessibilityHidden(true)
            Text(title)
            Spacer()
            Text(detail)
        }
        .font(.system(.headline, design: .rounded, weight: .bold))
        .foregroundStyle(Color.ink)
        .textCase(nil)
    }
}

private struct ShopButton: View {
    let emoji: String
    let title: String
    let color: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(emoji).font(.title).accessibilityHidden(true)
                Text(title).font(.system(.footnote, design: .rounded, weight: .bold)).multilineTextAlignment(.center)
            }
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.vertical, 12).padding(.horizontal, 6)
            .background(color, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct BudgetSummary: View {
    @EnvironmentObject private var store: AppStore
    let items: [ShoppingItem]

    var body: some View {
        let cost = items.reduce(0) { $0 + $1.cost }
        let budget = store.profile.weeklyBudget
        let over = cost > budget
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Estimated basket").font(.subheadline).foregroundStyle(.secondary)
                    Text(cost.money).font(.system(.largeTitle, design: .rounded, weight: .heavy)).monospacedDigit()
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Budget \(budget.money)").font(.subheadline).foregroundStyle(.secondary)
                    Text(over ? "\((cost - budget).money) over" : "\((budget - cost).money) left")
                        .font(.headline).foregroundStyle(over ? Color.danger : Color.brand)
                }
            }
            ProgressView(value: min(cost, budget), total: max(budget, 1)).tint(over ? Color.danger : Color.brand)
            if over, let priciest = items.max(by: { $0.cost < $1.cost }) {
                Label("\(priciest.name) is your biggest cost (\(priciest.cost.money)). Try fewer servings, or another recipe.", systemImage: "lightbulb.fill")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }
}

struct ShoppingRow: View {
    @EnvironmentObject private var store: AppStore
    let item: ShoppingItem

    var body: some View {
        let on = store.checked.contains(item.id)
        Button {
            if on { store.checked.remove(item.id) } else { store.checked.insert(item.id) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(on ? Color.brand : Color.ink.opacity(0.4))
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).strikethrough(on).foregroundStyle(Color.ink.opacity(on ? 0.6 : 1))
                    Text(amount + (item.recipes.isEmpty ? " · added by you" : " · for " + item.recipes.joined(separator: ", ") + (item.own ? ", and extra" : ""))).font(.caption).multilineTextAlignment(.leading).foregroundStyle(Color.ink.opacity(0.7))
                }
                Spacer()
                Text("≈ \(item.cost.money)").font(.subheadline).foregroundStyle(Color.ink.opacity(0.7)).monospacedDigit()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .swipeActions {
            Button("Have it") {
                store.pantry.append(PantryItem(name: item.name, qty: item.qty, unit: item.unit))
            }
            .tint(.brand)
            if item.own, let food = Foods.named(item.name) {
                Button(item.recipes.isEmpty ? "Remove" : "Remove extra", role: .destructive) { store.setPacks(food, 0) }
            }
        }
        .accessibilityLabel("\(item.name), \(amount), about \(item.cost.money)")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var amount: String { store.profile.unit.shopAmount(item.qty, item.unit) }
}

struct PantrySheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if store.pantry.isEmpty {
                    ContentUnavailableView("Pantry is empty", systemImage: "cabinet",
                                           description: Text("Swipe left on a shopping item and tap “Have it” to move it here. Pantry items are subtracted from your list."))
                } else {
                    Section {
                        ForEach(store.pantry) { p in
                            LabeledContent(p.name, value: store.profile.unit.shopAmount(p.qty, p.unit))
                        }
                        .onDelete { store.pantry.remove(atOffsets: $0) }
                    } footer: {
                        Text("Swipe to remove an item. It returns to your shopping list.")
                    }
                }
            }
            .navigationTitle("Pantry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
