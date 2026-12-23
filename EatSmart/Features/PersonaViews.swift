import SwiftUI

extension Persona {
    var tint: Color {
        switch self {
        case .solo: .peach
        case .busy: .sky
        case .saver: .mint
        case .athlete: .lilac
        case .foodie: .butter
        }
    }
    var picture: String {
        switch self {
        case .solo, .foodie: "Sprout-cooking"
        case .saver: "Sprout-shopping"
        case .athlete: "Sprout-training"
        case .busy: "Sprout"
        }
    }
}

extension Profile {
    /// Plain words for people who don't want fitness language.
    func title(of goal: Goal) -> String {
        guard !showsMacros else { return goal.label }
        return switch goal {
        case .muscle: "Gain weight and get stronger"
        case .fatLoss: "Lose weight"
        case .recomp: "Same weight, but fitter"
        case .performance: "Have more energy for sport"
        }
    }
    func detail(of goal: Goal) -> String {
        guard !showsMacros else { return goal.detail }
        return switch goal {
        case .muscle: "Bigger, filling meals."
        case .fatLoss: "Filling meals with a bit less energy."
        case .recomp: "Balanced meals, nothing extreme."
        case .performance: "Plenty of energy from rice, pasta and oats."
        }
    }
}

/// Sprout talks to each kind of person in their own way.
struct SproutBubble: View {
    let text: String
    let picture: String

    var body: some View {
        HStack(alignment: .center, spacing: 6) {
            Image(picture).resizable().scaledToFit().frame(width: 84, height: 96).accessibilityHidden(true)
            Text(text)
                .font(.system(.headline, design: .rounded))
                .padding(16)
                .background(.white, in: UnevenRoundedRectangle(topLeadingRadius: 22, bottomLeadingRadius: 4, bottomTrailingRadius: 22, topTrailingRadius: 22, style: .continuous))
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color.ink)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Sprout says: \(text)")
    }
}

struct PersonaPicker: View {
    @Binding var profile: Profile

    var body: some View {
        VStack(spacing: 10) {
            ForEach(Persona.allCases) { p in
                let on = profile.persona == p
                Button {
                    guard !on else { return }
                    profile.persona = p
                    profile.cookStyle = p.defaultStyle
                    profile.skill = p.defaultSkill
                } label: {
                    HStack(spacing: 14) {
                        Text(p.emoji).font(.system(size: 34)).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.label).font(.system(.headline, design: .rounded)).multilineTextAlignment(.leading)
                            Text(p.detail).font(.subheadline).opacity(0.75).multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(Color.ink)
                    .joyCard(p.tint, padding: 16)
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(on ? Color.ink : .clear, lineWidth: 2.5))
                    .overlay(alignment: .topTrailing) {
                        if on { Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color.ink).padding(10) }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// For people who set up the app before it asked who they are.
struct PersonaPrompt: View {
    @State private var open = false

    var body: some View {
        Button { open = true } label: {
            HStack(spacing: 12) {
                Text("👋").font(.system(size: 34)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Make this plan fit your life").font(.system(.headline, design: .rounded))
                    Text("Live alone? No time? Can't cook? Tell Sprout.").font(.subheadline).opacity(0.75).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.subheadline.weight(.bold))
            }
            .foregroundStyle(Color.ink)
            .joyCard(.peach)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $open) { PersonaSheet() }
    }
}

struct PersonaSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var draft = Profile()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    PersonaPicker(profile: $draft)
                    if draft.persona != nil {
                        SectionTitle("How do you like to cook?")
                        SingleChoice(selection: Binding(get: { draft.style }, set: { draft.cookStyle = $0 }), detail: { $0.detail }, symbol: { $0.symbol })
                    }
                }
                .padding(16)
            }
            .joyBackground(draft.persona?.tint ?? .peach)
            .navigationTitle("Which sounds like you?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .safeAreaInset(edge: .bottom) {
                Button("Update my plan") {
                    store.profile = draft
                    store.applyProfileChanges()
                    dismiss()
                }
                .buttonStyle(.primary)
                .disabled(draft.persona == nil)
                .padding(16)
                .background(.bar)
            }
        }
        .onAppear { draft = store.profile }
    }
}

// MARK: Weekly cooking

struct BatchCard: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let dishes = store.batch
        if !dishes.isEmpty {
            let left = dishes.filter { !store.isCooked($0) }
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(left.isEmpty ? "Cooking done. Enjoy your week!" : "Cook once for your week")
                            .font(.system(.title3, design: .rounded, weight: .heavy))
                        Text(left.isEmpty ? "From here you only heat up a box."
                             : "\(left.count) easy dish\(left.count == 1 ? "" : "es"), about \(minutes(left)) minutes. Pick any day that suits you.")
                            .font(.subheadline).opacity(0.75)
                    }
                    Spacer(minLength: 0)
                    Text("🍱").font(.system(size: 40)).accessibilityHidden(true)
                }
                ForEach(dishes) { dish in row(dish) }
                Label("Use your biggest pot. Cool the food quickly and put it away within 2 hours. Move a frozen box to the fridge the night before.", systemImage: "snowflake")
                    .font(.footnote).opacity(0.8)
            }
            .foregroundStyle(Color.ink)
            .joyCard(Color(hex: 0xFFC98A), padding: 18)
        }
    }

    /// Bigger pots take a little longer than one portion.
    private func minutes(_ dishes: [BatchDish]) -> Int {
        Int((Double(dishes.reduce(0) { $0 + $1.recipe.totalTime }) * 1.3 / 5).rounded(.up) * 5)
    }

    /// The fridge split only holds on the day of cooking, so a cooked dish just says what is left.
    private func boxes(_ dish: BatchDish, done: Bool) -> String {
        let count = "\(dish.days.count) box\(dish.days.count == 1 ? "" : "es")"
        if done { return count + " left. In the fridge, eat within 3 days of cooking." }
        return count + " · \(dish.fridgeBoxes) fridge" + (dish.freezerBoxes > 0 ? ", \(dish.freezerBoxes) freezer" : "")
    }

    private func row(_ dish: BatchDish) -> some View {
        let done = store.isCooked(dish)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                FoodTile(emoji: dish.recipe.emoji, photo: dish.recipe.id, size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(dish.recipe.title).font(.system(.headline, design: .rounded)).strikethrough(done)
                    Text(boxes(dish, done: done))
                        .font(.subheadline).opacity(0.75)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                if !done {
                    NavigationLink { RecipeDetailView(recipe: dish.recipe, servings: dish.servings) } label: {
                        Text("Show me how").font(.subheadline.weight(.bold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 44).background(Color.ink, in: Capsule())
                    }
                }
                Button { withAnimation(.bouncy) { store.setCooked(dish, !done) } } label: {
                    Text(done ? "Not cooked yet" : "It's cooked").font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 44).background(Color.canvas, in: Capsule())
                }
            }
            .buttonStyle(.plain)
        }
        .joyCard(.white, padding: 12)
    }
}

/// How the week works, shown after setup to people who cook once.
struct WeekHowTo: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let dishes = store.batch
        VStack(alignment: .leading, spacing: 14) {
            Text("How your week works").font(.system(.title3, design: .rounded, weight: .heavy))
            step("🍳", "Cook once", dishes.isEmpty ? "A few easy dishes in one go." : dishes.map(\.recipe.title).joined(separator: " and ") + ". Sprout shows you every step.")
            step("🍱", "Fill your boxes", "Some for the fridge, the rest for the freezer.")
            step("♨️", "Heat and eat", "Lunch and dinner are ready. Breakfast takes 5 minutes.")
        }
        .foregroundStyle(Color.ink)
        .joyCard(.white)
    }

    private func step(_ emoji: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(emoji).font(.title).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(.headline, design: .rounded))
                Text(detail).font(.subheadline).opacity(0.75)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: Treats

struct TreatCard: View {
    @EnvironmentObject private var store: AppStore
    @State private var choosing = false

    var body: some View {
        let ready = store.treatsReady > 0
        let filled = ready ? AppStore.daysPerTreat : AppStore.daysPerTreat - store.daysToNextTreat
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text(ready ? "🎉" : "🍦").font(.system(size: 38)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(ready ? "Treat time!" : "Your next treat").font(.system(.headline, design: .rounded))
                    Text(ready ? "Ice cream? A milkshake? You choose, or keep it for later."
                         : "\(store.daysToNextTreat) more day\(store.daysToNextTreat == 1 ? "" : "s") with a meal ticked. No need to be perfect.")
                        .font(.subheadline).opacity(0.75)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                ForEach(0..<AppStore.daysPerTreat, id: \.self) { i in
                    Capsule().fill(i < filled ? Color(hex: 0xE0568B) : .white).frame(height: 10)
                }
            }
            .accessibilityHidden(true)
            if ready {
                Button("Choose my treat") { choosing = true }.buttonStyle(.primary)
            }
            if let last = store.treats.last {
                Text("Last one: \(last.emoji) \(last.name)").font(.footnote).opacity(0.75)
            }
        }
        .foregroundStyle(Color.ink)
        .joyCard(Color(hex: 0xFFD9E6))
        .sheet(isPresented: $choosing) { TreatSheet() }
    }
}

struct TreatSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var own = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text("Enjoy it. It's outside your plan, doesn't change your numbers, and there's nothing to make up for afterwards.")
                        .font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                        ForEach(Treat.ideas, id: \.name) { t in
                            Button { pick(t.name, t.emoji) } label: {
                                VStack(spacing: 6) {
                                    Text(t.emoji).font(.system(size: 40))
                                    Text(t.name).font(.system(.subheadline, design: .rounded, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .frame(maxWidth: .infinity, minHeight: 100)
                                .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    HStack {
                        TextField("Something else", text: $own).submitLabel(.done)
                        Button("Add") { pick(own.trimmingCharacters(in: .whitespaces), "💛") }
                            .font(.headline)
                            .disabled(own.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    .joyCard(.white)
                    if !store.profile.allergies.isEmpty {
                        Label("Check the label for \(store.profile.allergies.map { $0.label.lowercased() }.sorted().joined(separator: ", ")). Treats aren't filtered for allergies.", systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.medium))
                    }
                }
                .foregroundStyle(Color.ink)
                .padding(16)
            }
            .joyBackground(Color(hex: 0xFFD9E6))
            .navigationTitle("Pick your treat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Later") { dismiss() } } }
        }
    }

    private func pick(_ name: String, _ emoji: String) {
        store.enjoy(name, emoji)
        dismiss()
    }
}
