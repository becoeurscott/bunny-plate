import SwiftUI

/// The main card on Home. Each kind of person opens the app for a different reason, so each gets a different one.
struct HomeHero: View {
    @EnvironmentObject private var store: AppStore
    let day: PlanDay

    private var next: (meal: PlannedMeal, recipe: Recipe)? {
        for m in day.meals where !m.done {
            if let r = SampleData.recipe(m.recipeID) { return (m, r) }
        }
        return nil
    }

    var body: some View {
        switch store.profile.persona {
        case .solo: SoloHero(next: next)
        case .busy: BusyHero(next: next)
        case .saver: SaverHero(day: day)
        case .foodie: FoodieHero(next: next)
        case .athlete, nil: TodayCard(day: day)
        }
    }
}

/// Dark main button plus a light "I had this" next to it.
private struct HeroActions: View {
    @EnvironmentObject private var store: AppStore
    let meal: PlannedMeal
    let recipe: Recipe
    /// Empty when there is nothing to cook.
    let cook: String

    var body: some View {
        HStack(spacing: 8) {
            if !cook.isEmpty {
                NavigationLink { RecipeDetailView(recipe: recipe, servings: meal.servings) } label: { pill(cook, dark: true) }
            }
            Button { withAnimation(.bouncy) { store.toggleDone(meal) } } label: { pill("I had this", dark: cook.isEmpty) }
        }
        .buttonStyle(.plain)
    }

    private func pill(_ text: String, dark: Bool) -> some View {
        Text(text).font(.system(.headline, design: .rounded))
            .foregroundStyle(dark ? .white : Color.ink)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(dark ? Color.ink : .white, in: Capsule())
            .contentShape(Capsule())
    }
}

private struct AllDone: View {
    let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("That's today sorted! 🎉").font(.system(.title2, design: .rounded, weight: .heavy))
            Text("Nothing left to do. See you tomorrow.").font(.subheadline).opacity(0.75)
        }
        .foregroundStyle(Color.ink)
        .joyCard(color, padding: 22)
    }
}

// MARK: Lives alone, can't cook: one thing to do, nothing else to think about

private struct SoloHero: View {
    @EnvironmentObject private var store: AppStore
    let next: (meal: PlannedMeal, recipe: Recipe)?

    var body: some View {
        let toCook = store.batch.filter { !store.isCooked($0) }.count
        VStack(spacing: 14) {
            if let next {
                let ready = store.isCooked(next.meal, day: store.todayIndex)
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        FoodTile(emoji: next.recipe.emoji, photo: next.recipe.id, size: 112)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Your next meal").font(.subheadline.weight(.bold)).opacity(0.7)
                            Text(next.recipe.title).font(.system(.title2, design: .rounded, weight: .heavy))
                                .lineLimit(3).minimumScaleFactor(0.7)
                        }
                        Spacer(minLength: 0)
                    }
                    Label(ready ? "Your box is ready. \(next.recipe.reheat)" : next.recipe.nightBefore ? "Mix it the night before. \(next.recipe.steps.count) small steps, no cooking." : next.recipe.cook == 0 ? "No cooking. Just \(next.recipe.steps.count) small steps." : "\(next.recipe.steps.count) small steps. Sprout shows you each one.",
                          systemImage: ready ? "microwave.fill" : "hand.thumbsup.fill")
                        .font(.subheadline.weight(.medium))
                    HeroActions(meal: next.meal, recipe: next.recipe, cook: ready ? "" : "Show me how")
                }
                .foregroundStyle(Color.ink)
                .joyCard(Color(hex: 0xFFC98A), padding: 18)
            } else {
                AllDone(color: Color(hex: 0xFFC98A))
            }
            if store.profile.style == .weekly, !store.batch.isEmpty {
                let boxes = store.batch.filter { store.isCooked($0) }.reduce(0) { $0 + $1.days.count }
                Button { store.tab = .plan } label: {
                    HStack(spacing: 12) {
                        Text("🍱").font(.system(size: 36)).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(boxes == 0 ? "No boxes yet" : "\(boxes) box\(boxes == 1 ? "" : "es") left this week").font(.system(.headline, design: .rounded))
                            Text(toCook == 0 ? "Everything is cooked. Well done!" : "\(toCook) easy dish\(toCook == 1 ? "" : "es") to cook when you're ready")
                                .font(.subheadline).opacity(0.75).multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(Color.ink)
                    .joyCard(.white)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: No time: minutes first, and the quickest ways out

private struct BusyHero: View {
    @EnvironmentObject private var store: AppStore
    let next: (meal: PlannedMeal, recipe: Recipe)?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let next {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center, spacing: 16) {
                        VStack(spacing: -4) {
                            Text("\(next.recipe.totalTime)").font(.system(size: 64, weight: .heavy, design: .rounded)).monospacedDigit()
                            Text("minutes").font(.subheadline.weight(.bold))
                        }
                        .accessibilityElement(children: .combine)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Next: \(next.meal.meal.label.lowercased())").font(.subheadline.weight(.bold)).opacity(0.7)
                            Text(next.recipe.title).font(.system(.title3, design: .rounded, weight: .heavy)).lineLimit(3).minimumScaleFactor(0.7)
                            if next.recipe.nightBefore { Text("Mix it the night before").font(.caption.weight(.semibold)) }
                        }
                        Spacer(minLength: 0)
                    }
                    HeroActions(meal: next.meal, recipe: next.recipe, cook: "Start now")
                }
                .foregroundStyle(Color.ink)
                .joyCard(Color(hex: 0x9FD2FA), padding: 18)

                let faster = store.options(for: next.meal).filter { $0.id != next.recipe.id && $0.totalTime <= 15 && !$0.nightBefore }.sorted { $0.totalTime < $1.totalTime }
                if !faster.isEmpty {
                    SectionTitle("Or swap it in one tap")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(faster) { r in
                                Button { withAnimation(.snappy) { store.replace(next.meal, with: r) } } label: {
                                    HStack(spacing: 10) {
                                        FoodTile(emoji: r.emoji, photo: r.id, size: 54)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(r.title).font(.system(.subheadline, design: .rounded, weight: .bold)).lineLimit(1)
                                            Text("\(r.totalTime) min\(r.cook == 0 ? " · no cooking" : "")").font(.caption).opacity(0.75)
                                        }
                                    }
                                    .foregroundStyle(Color.ink)
                                    .padding(8).padding(.trailing, 10)
                                    .background(.white, in: Capsule())
                                }
                                .buttonStyle(.plain)
                                .accessibilityHint("Swaps your next meal")
                            }
                        }
                    }
                }
            } else {
                AllDone(color: Color(hex: 0x9FD2FA))
            }
        }
    }
}

// MARK: Watching money: what's left, and what today costs

private struct SaverHero: View {
    @EnvironmentObject private var store: AppStore
    let day: PlanDay

    var body: some View {
        let budget = store.profile.weeklyBudget, cost = store.basketCost
        let left = budget - cost
        let today = store.cost(of: day)
        VStack(spacing: 10) {
            Button { store.tab = .shopping } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(left >= 0 ? "Left this week" : "Over budget this week").font(.subheadline.weight(.bold)).opacity(0.7)
                            Text(abs(left).money).font(.system(size: 54, weight: .heavy, design: .rounded)).monospacedDigit()
                                .foregroundStyle(left >= 0 ? Color.ink : Color(hex: 0xA02A26))
                        }
                        Spacer()
                        Image("Sprout-shopping").resizable().scaledToFit().frame(width: 92, height: 92).accessibilityHidden(true)
                    }
                    ProgressView(value: min(cost, budget), total: max(budget, 1)).tint(left >= 0 ? .brandDark : .danger)
                    HStack {
                        Text(store.cart.isEmpty ? "Choose what you'll cook to see the cost" : "Your list costs about \(cost.money) of \(budget.money)").font(.subheadline)
                        Spacer()
                        Image(systemName: "chevron.right").font(.subheadline.weight(.bold))
                    }
                }
                .foregroundStyle(Color.ink)
                .joyCard(Color(hex: 0x8FD6A8), padding: 18)
            }
            .buttonStyle(.plain)
            HStack(spacing: 10) {
                StatTile(value: today.money, label: "today's food", tint: .butter)
                StatTile(value: (today / Double(max(day.meals.count, 1))).money, label: "a meal", tint: .peach)
                StatTile(value: "\(store.shopping.count - store.checked.count)", label: "left to buy", tint: .sky)
            }
        }
    }
}

// MARK: Loves cooking: big food pictures and new ideas

private struct FoodieHero: View {
    @EnvironmentObject private var store: AppStore
    let next: (meal: PlannedMeal, recipe: Recipe)?

    var body: some View {
        VStack(spacing: 14) {
            if let next {
                NavigationLink { RecipeDetailView(recipe: next.recipe, servings: next.meal.servings) } label: {
                    Color.clear
                        .frame(height: 330)
                        .overlay {
                            if let image = UIImage(named: "food-" + next.recipe.id) {
                                Image(uiImage: image).resizable().scaledToFill()
                            } else {
                                Color.butter.overlay { Text(next.recipe.emoji).font(.system(size: 120)) }
                            }
                        }
                        .overlay(alignment: .bottomLeading) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("On the menu for \(next.meal.meal.label.lowercased())").font(.subheadline.weight(.bold))
                                Text(next.recipe.title).font(.system(.title, design: .rounded, weight: .heavy)).multilineTextAlignment(.leading)
                                Text(next.recipe.blurb).font(.subheadline).multilineTextAlignment(.leading)
                                Text("Let's cook").font(.subheadline.weight(.bold)).foregroundStyle(Color.ink)
                                    .padding(.horizontal, 18).padding(.vertical, 10).background(.white, in: Capsule()).padding(.top, 8)
                            }
                            .foregroundStyle(.white)
                            .padding(20)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(LinearGradient(colors: [.black.opacity(0.35), .black.opacity(0.85)], startPoint: .top, endPoint: .init(x: 0.5, y: 0.5)).mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.18)], startPoint: .top, endPoint: .bottom)).padding(.top, -30))
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                AllDone(color: .butter)
            }
        }
    }
}

/// Recipes this person hasn't got on this week's plan.
struct FreshIdeas: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let planned = Set(store.currentWeek.flatMap(\.meals).map(\.recipeID) + store.cart.map(\.id))
        let new = store.eligible.filter { !planned.contains($0.id) }
        if !new.isEmpty {
            VStack(spacing: 10) {
                SectionTitle("Not on your plan yet")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(new) { r in
                            NavigationLink { RecipeDetailView(recipe: r) } label: { RecipeCard(recipe: r).frame(width: 190) }
                                .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}
