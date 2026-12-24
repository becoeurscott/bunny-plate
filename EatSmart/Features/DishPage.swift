import SwiftUI

/// How a recipe's name is broken into the few big lines at the top of its page.
enum DishLook {
    private static let titles: [String: [String]] = ["chicken-rice": ["Chicken", "& Rice"]]

    /// Two lines, as even as possible, so the numbers below stay in view. Works for recipes that come from the server too.
    static func title(_ recipe: Recipe) -> [String] { titles[recipe.id] ?? lines(recipe.title) }

    static func lines(_ title: String) -> [String] {
        let words = title.split(separator: " ").map(String.init)
        guard words.count > 1 else { return words }
        let ways = (1..<words.count).map { [words[..<$0].joined(separator: " "), words[$0...].joined(separator: " ")] }
        // A line never ends on "&", so "Chicken & Rice" breaks before it.
        return ways.filter { !$0[0].hasSuffix("&") }.min { max($0[0].count, $0[1].count) < max($1[0].count, $1[1].count) } ?? [title]
    }
}

private extension Color {
    /// Only ever means "tap this" on the new page. Never use it for decoration.
    static let signal = Color(hex: 0xE8590C)
    static let dishGreen = Color(hex: 0x9BDCB2)
}

/// The recipe page. Big type at the back, the dish in the middle, buttons on top.
/// A cut-out photo named "dish-<recipe id>" is used when there is one, then the normal photo on a round plate, then the emoji.
struct DishPage: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let recipe: Recipe
    @Binding var servings: Double
    @State private var have: Set<String> = []
    @State private var cooking = false
    @State private var addedTo: String?
    @State private var arrived = false

    private var isFavorite: Bool { store.favorites.contains(recipe.id) }
    private var shown: Bool { arrived || reduceMotion }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                    // The green scrolls away with the dish. It reaches far up so pulling down shows no gap.
                    .background {
                        VStack(spacing: 0) {
                            Color.dishGreen.frame(height: 1000)
                            LinearGradient(stops: [.init(color: .dishGreen, location: 0.3), .init(color: .canvas, location: 0.92)], startPoint: .top, endPoint: .bottom)
                        }
                        .padding(.top, -1000)
                    }
                VStack(alignment: .leading, spacing: 28) {
                    numbers
                    ingredients
                    method
                    storage
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 24)
        }
        .background { Color.canvas.ignoresSafeArea() }
        .foregroundStyle(Color.ink)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: "\(recipe.title): \(recipe.kcal) kcal, \(recipe.protein) g protein per serving. From Bunny Plate.") {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                Button { store.toggleFavorite(recipe.id) } label: {
                    BlurSwap(on: isFavorite, off: "heart", onSymbol: "heart.fill")
                }
                .accessibilityLabel(isFavorite ? "Remove favorite" : "Add favorite")
                .sensoryFeedback(.success, trigger: isFavorite) { _, on in on }
            }
        }
        .tint(.signal)
        .safeAreaInset(edge: .bottom) { actions }
        .fullScreenCover(isPresented: $cooking) { CookingModeView(recipe: recipe).tint(.brand) }
        .alert("Added to \(addedTo ?? "")", isPresented: Binding(get: { addedTo != nil }, set: { if !$0 { addedTo = nil } })) {
            Button("OK") {}
        } message: {
            Text("Its ingredients are now on your shopping list.")
        }
        .onAppear { arrived = true }
    }

    // MARK: Hero

    private var hero: some View {
        VStack(spacing: 0) {
            // Back: the name, wiped in from below. It scrolls slower than the dish, so the dish slides over it.
            ViewThatFits(in: .horizontal) {
                ForEach([104, 92, 80, 70, 60, 52, 44, 36], id: \.self) { name($0) }
            }
            .foregroundStyle(Color.brandDark)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .mask(alignment: .bottom) { Rectangle().scaleEffect(y: shown ? 1 : 0, anchor: .bottom) }
            .animation(reduceMotion ? nil : .smooth(duration: 0.55).delay(0.12), value: arrived)
            .visualEffect { [reduceMotion] content, proxy in
                let up = proxy.bounds(of: .scrollView)?.minY ?? 0
                return content.offset(y: reduceMotion ? 0 : max(0, up) * 0.35)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(recipe.title)
            .accessibilityAddTraits(.isHeader)

            // Middle: the dish.
            dish
                .scaleEffect(shown ? 1 : 0.9)
                .offset(y: shown ? 0 : 40)
                .animation(reduceMotion ? nil : .spring(duration: 0.6, bounce: 0.25), value: arrived)
                .accessibilityHidden(true)
        }
    }

    /// Every line at the same size. The page picks the biggest size that fits.
    private func name(_ size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: -size * 0.35) {
            ForEach(DishLook.title(recipe), id: \.self) { line in
                Text(line).font(.system(size: size, weight: .black, design: .rounded)).tracking(-size / 26).lineLimit(1)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    @ViewBuilder private var dish: some View {
        if UIImage(named: "dish-" + recipe.id) != nil {
            // This photo is cut on its left side, so that side sits just off the screen.
            Image("dish-" + recipe.id).resizable().scaledToFit()
                .background(alignment: .bottom) { shade }
                .padding(.leading, -14).padding(.trailing, 8).padding(.top, -34)
        } else {
            Circle().fill(.white)
                .overlay {
                    if let photo = UIImage(named: "food-" + recipe.id) {
                        Color.clear.overlay { Image(uiImage: photo).resizable().scaledToFill() }.clipShape(Circle()).padding(10)
                    } else {
                        Text(recipe.emoji).font(.system(size: 150))
                    }
                }
                .frame(maxWidth: 280)
                .aspectRatio(1, contentMode: .fit)
                .background(alignment: .bottom) { shade }
                .padding(.horizontal, 30).padding(.top, 2).padding(.bottom, 14)
        }
    }

    private var shade: some View {
        Ellipse().fill(Color.brandDark.opacity(0.45)).frame(height: 90).padding(.horizontal, 50).blur(radius: 26).offset(y: 14)
    }

    // MARK: Details

    /// One number that matters for the goal, big. The rest small.
    private var numbers: some View {
        let calories = store.profile.goal == .fatLoss
        func grams(_ n: Int) -> String { "\(Int(Double(n) * servings)) g" }
        let kcal = Int(Double(recipe.kcal) * servings)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text(calories ? "\(kcal)" : grams(recipe.protein))
                        .font(.system(size: 64, weight: .black, design: .rounded))
                        .contentTransition(.numericText())
                    Text(calories ? "kcal" : "protein").font(.system(.headline, design: .rounded))
                }
                .lineLimit(1).minimumScaleFactor(0.5)
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                servingButtons
            }
            Text([calories ? grams(recipe.protein) + " protein" : "\(kcal) kcal", grams(recipe.carbs) + " carbs", grams(recipe.fat) + " fat"].joined(separator: "  ·  "))
                .font(.footnote.weight(.semibold)).monospacedDigit()
                .contentTransition(.numericText())
            Text("\(recipe.blurb) Prep \(recipe.prep) min, cook \(recipe.cook) min. \(recipe.difficulty.label).")
                .font(.footnote).foregroundStyle(Color.ink.opacity(0.7))
        }
        .animation(.snappy, value: servings)
    }

    private var servingButtons: some View {
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                round("minus", "Fewer servings", off: servings <= 0.5) { servings = max(0.5, servings - 0.5) }
                round("plus", "More servings", off: servings >= 30) { servings = min(30, servings + 0.5) }
            }
            Text("\(servings.clean) serving\(servings == 1 ? "" : "s") · \((recipe.costPerServing * servings).money)")
                .font(.caption.weight(.semibold)).monospacedDigit().lineLimit(1)
        }
        .fixedSize()
    }

    private func round(_ symbol: String, _ label: String, off: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.headline.weight(.heavy))
                .foregroundStyle(Color.signal)
                .frame(width: 48, height: 48)
                .background(.white, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(off).opacity(off ? 0.4 : 1)
        .accessibilityLabel(label)
        .accessibilityValue(servings.clean)
    }

    private var ingredients: some View {
        VStack(alignment: .leading, spacing: 6) {
            heading("Ingredients")
            ForEach(recipe.ingredients) { ing in
                let on = have.contains(ing.id)
                Button {
                    if on { have.remove(ing.id) } else { have.insert(ing.id) }
                } label: {
                    HStack(spacing: 12) {
                        BlurSwap(on: on, off: "circle", onSymbol: "checkmark.circle.fill").font(.title3).foregroundStyle(Color.signal)
                        Text(ing.name).strikethrough(on)
                        Spacer()
                        Text(store.profile.unit.recipeAmount(ing.qty * servings / Double(recipe.servings), ing.unit, of: ing.name))
                            .foregroundStyle(Color.ink.opacity(0.7)).monospacedDigit()
                    }
                    .opacity(on ? 0.55 : 1)
                    .frame(minHeight: 46)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
            ShoppingListButton(recipe: recipe, servings: servings).padding(.top, 6)
            Text(SampleData.pricesNote).font(.caption2).foregroundStyle(Color.ink.opacity(0.65)).padding(.top, 4)
        }
    }

    private var method: some View {
        VStack(alignment: .leading, spacing: 18) {
            heading("Method")
            ForEach(Array(recipe.steps.enumerated()), id: \.offset) { n, step in
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("\(n + 1)").font(.system(.title, design: .rounded, weight: .black)).foregroundStyle(Color.brandDark)
                        .frame(width: 28, alignment: .leading)
                    Text(step.text)
                }
            }
        }
    }

    private var storage: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("Storage")
            Label(recipe.storage, systemImage: "refrigerator")
            Label(recipe.reheat, systemImage: "microwave")
            if !recipe.allergens.isEmpty {
                Label("Contains: " + recipe.allergens.map(\.label).joined(separator: ", "), systemImage: "exclamationmark.triangle").fontWeight(.semibold)
            }
        }
        .font(.footnote)
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.system(.title2, design: .rounded, weight: .black)).accessibilityAddTraits(.isHeader)
    }

    // MARK: Front: buttons

    private var actions: some View {
        HStack(spacing: 10) {
            Button { cooking = true } label: {
                Label("Start cooking", systemImage: "play.fill")
                    .font(.system(.title3, design: .rounded, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .background(Color.signal, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)

            Menu {
                let open = store.currentWeek.filter { $0.id >= store.todayIndex }
                if open.isEmpty { Text("Generate a plan first") }
                ForEach(open) { day in
                    Button(day.date.formatted(.dateTime.weekday(.wide).day())) {
                        store.add(recipe, toDay: day.id)
                        addedTo = day.date.formatted(.dateTime.weekday(.wide))
                    }
                }
            } label: {
                Image(systemName: "calendar.badge.plus").font(.title3.weight(.bold))
                    .foregroundStyle(Color.signal)
                    .frame(width: 60, height: 60)
                    .contentShape(Circle())
            }
            .menuOrder(.fixed)
            // Outside the menu, so pressing it doesn't flash a square.
            .background(.white, in: Circle())
            .accessibilityLabel("Add to plan")
        }
        .shadow(color: Color.ink.opacity(0.16), radius: 14, y: 6)
        .padding(.horizontal, 16)
        .padding(.top, 28)
        .padding(.bottom, 4)
        // Lets the page fade out behind the buttons instead of running into them.
        .background {
            LinearGradient(stops: [.init(color: .canvas.opacity(0), location: 0), .init(color: .canvas, location: 0.3)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }
}

/// Adds the ingredients to the shopping list, with a soft ring when it worked.
private struct ShoppingListButton: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let recipe: Recipe
    let servings: Double
    @State private var ring = false

    var body: some View {
        let on = store.isChosen(recipe)
        Button {
            withAnimation(.snappy) { store.choose(recipe, servings: on ? 0 : servings) }
            guard !on, !reduceMotion else { return }
            ring = true
            withAnimation(.easeOut(duration: 0.6)) { ring = false }
        } label: {
            HStack(spacing: 8) {
                BlurSwap(on: on, off: "cart.badge.plus", onSymbol: "checkmark")
                Text(on ? "On your list for \(store.amountText(recipe, servings: store.chosenServings(recipe))). Remove" : "Add to my shopping list")
            }
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(Color.signal)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(.white, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .background { Capsule().stroke(Color.signal, lineWidth: 3).padding(ring ? 0 : -10).opacity(ring ? 0.7 : 0) }
        .sensoryFeedback(.success, trigger: on) { _, on in on }
    }
}

/// Two symbols that melt into each other instead of jumping.
private struct BlurSwap: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let on: Bool
    let off: String
    let onSymbol: String

    var body: some View {
        ZStack {
            Image(systemName: off).modifier(Melt(visible: !on, still: reduceMotion))
            Image(systemName: onSymbol).modifier(Melt(visible: on, still: reduceMotion))
        }
        .animation(.smooth(duration: 0.28), value: on)
    }

    private struct Melt: ViewModifier {
        let visible: Bool
        let still: Bool
        func body(content: Content) -> some View {
            content.opacity(visible ? 1 : 0).blur(radius: visible || still ? 0 : 5).scaleEffect(visible || still ? 1 : 0.6)
        }
    }
}

// MARK: Growing from the card

extension View {
    /// The recipe card that grows into its page. Older phones than iOS 18 keep the normal slide.
    @ViewBuilder
    func growsIntoPage(_ recipe: Recipe, in space: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            matchedTransitionSource(id: recipe.id, in: space) { $0.clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous)) }
        } else { self }
    }

    @ViewBuilder
    func grownFromCard(_ recipe: Recipe, in space: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            navigationTransition(.zoom(sourceID: recipe.id, in: space))
        } else { self }
    }
}
