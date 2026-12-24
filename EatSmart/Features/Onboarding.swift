import SwiftUI

// MARK: Reusable pickers

struct SingleChoice<T: Choice>: View where T.AllCases: RandomAccessCollection {
    @Binding var selection: T
    var detail: ((T) -> String)?
    var symbol: ((T) -> String)?
    var title: ((T) -> String)?

    var body: some View {
        VStack(spacing: 10) {
            ForEach(T.allCases) { option in
                Button {
                    selection = option
                } label: {
                    HStack(spacing: 12) {
                        if let symbol {
                            Image(systemName: symbol(option)).frame(width: 28).foregroundStyle(Color.brand)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(title?(option) ?? option.label).font(.headline).multilineTextAlignment(.leading)
                            if let detail {
                                Text(detail(option)).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                            }
                        }
                        Spacer()
                        Image(systemName: selection == option ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(selection == option ? Color.brand : Color.secondary.opacity(0.4))
                    }
                    .padding(16)
                    .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(selection == option ? Color.brand : .clear, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == option ? .isSelected : [])
            }
        }
    }
}

struct MultiChoice<T: Choice>: View where T.AllCases: RandomAccessCollection {
    @Binding var selection: Set<T>

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
            ForEach(T.allCases) { option in
                let on = selection.contains(option)
                Button {
                    if on { selection.remove(option) } else { selection.insert(option) }
                } label: {
                    Text(option.label)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .foregroundStyle(on ? .white : Color.ink)
                        .background(on ? Color.ink : Color(.systemBackground), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

struct NumberRow: View {
    let label: String
    let unit: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step = 1.0

    var body: some View {
        Card {
            Stepper(value: $value, in: range, step: step) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(.subheadline).foregroundStyle(.secondary)
                    Text("\(value.clean) \(unit)").font(.title2.weight(.bold)).monospacedDigit()
                }
            }
        }
    }
}

// MARK: Onboarding

/// The first question is who you are. Everything after it, the order, words, colours and extras, follows from the answer.
struct OnboardingView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var server: CommunityServer
    @Environment(\.dismiss) private var dismiss
    @State private var calculating = false

    private var persona: Persona? { store.profile.persona }
    private var steps: [SetupStep] { SetupStep.all(for: store.profile, community: server.community) }
    /// The pages after the plan is made have their own headings.
    private var asking: Bool { ![.results, .projection, .testimonials].contains(step) }
    private var index: Int { persona == nil ? 0 : min(store.onboardingStep, steps.count - 1) }
    private var step: SetupStep { steps[index] }

    private var canContinue: Bool {
        switch step {
        case .persona: persona != nil
        case .about: !store.profile.name.trimmingCharacters(in: .whitespaces).isEmpty && has("age") && has("sex")
        case .body: has("height") && has("weight")
        case .review: store.canBuildPlan
        default: true
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Button {
                    if index == 0 { dismiss() } else { store.onboardingStep = index - 1 }
                } label: {
                    Image(systemName: index == 0 ? "xmark" : "chevron.left")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                        .background(.white, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(index == 0 ? "Close" : "Back")

                ProgressView(value: Double(index + 1), total: Double(steps.count))
                    .tint(.ink)
                    .accessibilityLabel("Step \(index + 1) of \(steps.count)")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if asking {
                        SproutBubble(text: (persona ?? .solo).line(step, goal: store.profile.goal), picture: persona?.picture ?? "Sprout")
                    }
                    content
                    if asking, step != .persona, let persona { LiveStrip(persona: persona, step: step) }
                }
                .padding(20)
            }
            .id(step)
            .scrollDismissesKeyboard(.interactively)

            Button(buttonTitle) { advance() }
                .buttonStyle(.primary)
                .disabled(!canContinue)
                .padding(.horizontal, 20)
                .padding(.bottom, 10)
        }
        .joyBackground(persona?.tint ?? .peach)
        .animation(.default, value: store.onboardingStep)
        .animation(.default, value: persona)
        .overlay {
            if calculating {
                CalculationView {
                    if store.generatePlan() { store.onboardingStep = steps.firstIndex(of: .results) ?? steps.count - 1 }
                    calculating = false
                }
                .transition(.opacity)
            }
        }
        .animation(.default, value: calculating)
    }

    private var buttonTitle: String {
        switch step {
        case .review: "Work out my plan"
        case .results: "See where it takes you"
        default: index == steps.count - 1 ? "Start day 1" : "Continue"
        }
    }

    private func advance() {
        switch step {
        case .review:
            calculating = true
        case _ where index == steps.count - 1:
            store.onboarded = true
            store.tab = .plan
            dismiss()
        default:
            if step == .body || step == .goal { suggestTarget() }
            store.onboardingStep = index + 1
        }
    }

    /// Keeps the goal weight on the right side of today's weight when the goal or weight changes.
    private func suggestTarget() {
        let w = store.profile.weightKg, target = store.profile.targetWeightKg
        switch store.profile.goal {
        // A small first step from their own weight, unless they already chose one that makes sense.
        case .muscle where target <= w || !has("target"): store.profile.targetWeightKg = min(unit.whole(w + 3), 200)
        case .fatLoss where target >= w || !has("target"): store.profile.targetWeightKg = max(unit.whole(w - 5), 40)
        case .recomp: store.profile.targetWeightKg = w
        default: break
        }
    }

    private var unit: Units { store.profile.unit }
    private func has(_ key: String) -> Bool { store.profile.entered?.contains(key) == true }

    private func title(_ text: String) -> some View {
        Text(text).font(.system(.title, design: .rounded, weight: .heavy)).foregroundStyle(Color.ink)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink.opacity(0.7))
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case .persona:
            title("Which sounds most like you?")
            PersonaPicker(profile: $store.profile)
        case .about:
            title("What should I call you?")
            Card {
                TextField("Your first name", text: $store.profile.name)
                    .textContentType(.givenName)
                    .font(.title3)
                    .submitLabel(.done)
            }
            EntryRow(label: "Age", unit: "years", key: "age", value: Binding(get: { Double(store.profile.age) }, set: { store.profile.age = Int($0) }), range: 18...90)
            label("Sex used for the energy estimate")
            Picker("Sex", selection: Binding<Sex?>(get: { has("sex") ? store.profile.sex : nil }, set: { if let s = $0 { store.profile.sex = s; store.markEntered("sex", true) } })) {
                ForEach(Sex.allCases) { Text($0.label).tag(Sex?.some($0)) }
            }
            .pickerStyle(.segmented)
        case .rhythm:
            title("How do you want to cook?")
            SingleChoice(selection: Binding(get: { store.profile.style }, set: { store.profile.cookStyle = $0 }), detail: { $0.detail }, symbol: { $0.symbol })
            NumberRow(label: "Meals per day", unit: "meals", value: meals, range: 2...5)
        case .kitchen:
            title(persona == .solo ? "What's in your kitchen?" : "Your kitchen")
            MultiChoice(selection: $store.profile.equipment)
            if persona != .solo && persona != .busy {
                label("Cooking skill")
                Picker("Cooking skill", selection: $store.profile.skill) {
                    ForEach(Skill.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            if !(persona ?? .solo).steps.contains(.rhythm) {
                NumberRow(label: "Meals per day", unit: "meals", value: meals, range: 2...5)
            }
        case .diet:
            title("What do you eat?")
            SingleChoice(selection: $store.profile.diet)
            label("Allergies (optional)")
            MultiChoice(selection: $store.profile.allergies)
            label("Foods you don't like (optional)")
            Card {
                TextField("e.g. tuna, broccoli", text: $store.profile.dislikes)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
            }
        case .goal:
            title("What's your goal?")
            SingleChoice(selection: $store.profile.goal, detail: { store.profile.detail(of: $0) }, symbol: { $0.symbol }, title: { store.profile.title(of: $0) })
        case .body:
            title("Your height and weight")
            Picker("Units", selection: Binding(get: { unit }, set: { store.profile.units = $0 })) {
                ForEach(Units.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            if unit == .us {
                FeetEntryRow()
            } else {
                EntryRow(label: "Height", unit: "cm", key: "height", value: Binding(get: { store.profile.heightCm.rounded() }, set: { store.profile.heightCm = $0 }), range: 130...220)
            }
            EntryRow(label: "Current weight", unit: unit.weightUnit, key: "weight",
                     value: Binding(get: { unit.fromKg(store.profile.weightKg) }, set: { store.profile.weightKg = unit.toKg($0) }), range: unit.weightRange)
                .id(unit)
        case .target:
            title("Where would you like to get to?")
            NumberRow(label: "Goal weight", unit: unit.weightUnit,
                      value: Binding(get: { unit.fromKg(store.profile.targetWeightKg) }, set: { store.profile.targetWeightKg = unit.toKg($0); store.markEntered("target", true) }),
                      range: unit.weightRange, step: unit.weightStep)
            label("Currently \(unit.weight(store.profile.weightKg))")
            LengthPreview(profile: store.profile)
        case .activity:
            title(persona == .athlete ? "Your training" : "How much do you move?")
            NumberRow(label: persona == .athlete ? "Training days per week" : "Days a week you exercise", unit: "days", value: Binding(get: { Double(store.profile.trainingDays) }, set: { store.profile.trainingDays = Int($0) }), range: 0...7)
            label("The rest of your day")
            SingleChoice(selection: $store.profile.activity)
        case .future:
            title("Picture this")
            if let ahead = NutritionEngine.projection(for: store.profile) {
                ProjectionCard(projection: ahead, unit: unit, from: store.date(ofDay: store.todayIndex), firstLook: true)
            }
        case .budget:
            title("Your weekly food budget")
            NumberRow(label: "Per week", unit: "USD", value: $store.profile.weeklyBudget, range: 25...300, step: 5)
        case .review:
            title("Does this look right?")
            SummaryCard(profile: store.profile)
            if !store.canBuildPlan {
                Label("There aren't enough recipes for these choices yet. Go back and try fewer dislikes or allergies you don't have, or add a stove or microwave if you own one.", systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline.weight(.medium))
                    .joyCard(.butter)
            }
        case .results:
            ResultsContent()
        case .projection:
            FinalProjectionContent()
        case .testimonials:
            TestimonialsContent(community: server.community)
        }
    }

    private var meals: Binding<Double> {
        Binding(get: { Double(store.profile.mealsPerDay) }, set: { store.profile.mealsPerDay = Int($0) })
    }
}

/// A small live extra under the questions, different for each kind of person.
struct LiveStrip: View {
    @EnvironmentObject private var store: AppStore
    let persona: Persona
    let step: SetupStep

    var body: some View {
        let t = store.targets
        switch persona {
        // Only once their own height and weight are in.
        case .athlete where ![.about, .diet, .kitchen, .budget].contains(step) && (store.profile.entered ?? []).isSuperset(of: ["height", "weight"]):
            HStack(spacing: 8) {
                StatTile(value: t.calories.formatted(), label: "kcal a day", tint: .peach)
                StatTile(value: "\(t.protein) g", label: "Protein", tint: .mint)
                StatTile(value: "\(t.carbs) g", label: "Carbs", tint: .butter)
            }
            .animation(.snappy, value: t)
        case .saver where step == .budget || step == .rhythm:
            HStack(spacing: 8) {
                StatTile(value: (store.profile.weeklyBudget / 7).money, label: "a day", tint: .butter)
                StatTile(value: (store.profile.weeklyBudget / 7 / Double(store.profile.mealsPerDay)).money, label: "a meal", tint: .peach)
            }
        case .foodie where step == .diet || step == .kitchen:
            StatTile(value: "\(store.eligible.count) of \(SampleData.recipes.count)", label: "recipes fit you", tint: .mint)
        default:
            EmptyView()
        }
    }
}

struct SummaryCard: View {
    let profile: Profile

    var body: some View {
        Card {
            VStack(spacing: 12) {
                row("Name", profile.name)
                if let p = profile.persona { row("Your style", "\(p.short) · \(profile.style.label.lowercased())") }
                row("Age", "\(profile.age)")
                row("Height / weight", "\(profile.unit.height(profile.heightCm)) · \(profile.unit.weight(profile.weightKg))")
                row("Goal", profile.title(of: profile.goal) + (profile.goal == .recomp ? "" : " → \(profile.unit.weight(profile.targetWeightKg))"))
                row("Training", "\(profile.trainingDays) days · \(profile.activity.label)")
                row("Diet", profile.diet.label)
                row("Allergies", profile.allergies.isEmpty ? "None" : profile.allergies.map(\.label).sorted().joined(separator: ", "))
                row("Kitchen", "\(profile.skill.label) · \(profile.equipment.map(\.label).sorted().joined(separator: ", "))")
                row("Budget", "\(profile.weeklyBudget.money) per week")
                row("Meals", "\(profile.mealsPerDay) per day")
            }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label).foregroundStyle(.secondary)
            Spacer(minLength: 16)
            Text(value).fontWeight(.medium).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }
}

struct ResultsContent: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let t = store.targets
        VStack(spacing: 18) {
            SproutView(size: 170, greet: .celebrate)
            Text("Your plan is ready, \(store.profile.name).")
                .font(.system(.title, weight: .heavy))
                .multilineTextAlignment(.center)
            LengthCard(estimate: ProgramEngine.estimate(for: store.profile), end: store.programEnd)
            if store.profile.style == .weekly { WeekHowTo() }
            GoalPhases(goal: store.profile.goal, days: store.programDays)
            if store.profile.showsMacros { TargetsCard(targets: t) }
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("How we got here").font(.headline)
                    Text("Your body uses about \(t.bmr) kcal at rest and about \(t.tdee) kcal with your activity. We adjusted that gently for your goal: \(store.profile.title(of: store.profile.goal).lowercased()).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ForEach(t.notes, id: \.self) { note in
                        Label(note, systemImage: "info.circle").font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            Card {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Estimated weekly groceries").font(.subheadline).foregroundStyle(.secondary)
                        Text(store.planCost.money).font(.title2.weight(.bold))
                    }
                    Spacer()
                    Text("of \(store.profile.weeklyBudget.money)").foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct TargetsCard: View {
    let targets: Targets

    var body: some View {
        Card {
            VStack(spacing: 14) {
                VStack(spacing: 0) {
                    Text("\(targets.calories)").font(.system(size: 44, weight: .heavy, design: .rounded)).monospacedDigit()
                    Text("kcal per day").foregroundStyle(.secondary)
                }
                HStack {
                    stat("Protein", targets.protein, .brand)
                    stat("Carbs", targets.carbs, .lavender)
                    stat("Fat", targets.fat, .amber)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func stat(_ label: String, _ grams: Int, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text("\(grams) g").font(.headline).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Plan length

/// Shows how the goal weight changes the plan's length while it is being chosen.
struct LengthPreview: View {
    let profile: Profile

    var body: some View {
        let e = ProgramEngine.estimate(for: profile)
        VStack(alignment: .leading, spacing: 4) {
            Text("About \(e.days) days").font(.system(.title2, design: .rounded, weight: .heavy)).contentTransition(.numericText())
            Text(e.reason).font(.subheadline).opacity(0.75)
            ForEach(NutritionEngine.targets(for: profile).notes.filter { $0.contains("healthy range") }, id: \.self) { note in
                Label(note, systemImage: "exclamationmark.triangle.fill").font(.subheadline.weight(.medium)).padding(.top, 6)
            }
        }
        .foregroundStyle(Color.ink)
        .joyCard(.butter)
        .animation(.snappy, value: e)
    }
}

struct LengthCard: View {
    let estimate: ProgramEstimate
    let end: Date?

    var body: some View {
        VStack(spacing: 6) {
            Text("Your plan lasts about").font(.subheadline.weight(.semibold)).opacity(0.75)
            Text("\(estimate.days) days").font(.system(size: 52, weight: .heavy, design: .rounded)).monospacedDigit()
            if let end { Text("until around \(end.formatted(.dateTime.day().month(.wide).year()))").font(.headline) }
            Text(estimate.reason).font(.footnote).opacity(0.75).multilineTextAlignment(.center).padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(Color.ink)
        .joyCard(Color(hex: 0xFFC98A), padding: 20)
        .accessibilityElement(children: .combine)
    }
}

struct GoalPhases: View {
    let goal: Goal
    let days: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("One day opens at a time").font(.system(.headline, design: .rounded))
            Text("Each day brings a few meal ideas for your goal. You choose, swap or have something else. Every 3 days, there's a treat of your choice.")
                .font(.subheadline).opacity(0.75)
            ForEach(0..<3, id: \.self) { i in
                let p = ProgramEngine.phase(goal: goal, day: (days * i + 2) / 3, total: days)
                HStack(alignment: .top, spacing: 12) {
                    Text("\(i + 1)").font(.system(.headline, design: .rounded, weight: .heavy))
                        .frame(width: 34, height: 34).background([Color.mint, .butter, .peach][i], in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text(p.name).font(.system(.subheadline, design: .rounded, weight: .bold))
                        Text(p.detail).font(.footnote).opacity(0.75)
                    }
                }
            }
        }
        .foregroundStyle(Color.ink)
        .joyCard(.white)
    }
}

/// Walks through the real sums behind the plan, one line at a time.
struct CalculationView: View {
    @EnvironmentObject private var store: AppStore
    let onDone: () -> Void
    @State private var shown = 0

    var body: some View {
        let t = store.targets
        let e = ProgramEngine.estimate(for: store.profile)
        let rows = [("bed.double.fill", "Energy your body uses at rest", "\(t.bmr.formatted()) kcal"),
                    ("figure.walk", "With your activity and training", "\(t.tdee.formatted()) kcal"),
                    (store.profile.goal.symbol, "Daily target for your goal", "\(t.calories.formatted()) kcal"),
                    ("calendar", "Days to get there", "\(e.days) days")]
        VStack(spacing: 14) {
            Spacer()
            SproutClipView(.cooking, size: 200)
            Text("Working out your plan…").font(.system(.title2, design: .rounded, weight: .heavy)).padding(.bottom, 8)
            ForEach(rows.indices, id: \.self) { i in
                HStack(spacing: 12) {
                    Image(systemName: rows[i].0).frame(width: 28)
                    Text(rows[i].1).font(.subheadline)
                    Spacer()
                    Text(rows[i].2).font(.system(.headline, design: .rounded, weight: .heavy)).monospacedDigit()
                }
                .joyCard([Color.lilac, .mint, .peach, .butter][i], padding: 14)
                .opacity(i < shown ? 1 : 0)
                .offset(y: i < shown ? 0 : 14)
                .accessibilityElement(children: .combine)
            }
            Spacer()
        }
        .foregroundStyle(Color.ink)
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .joyBackground(.peach)
        .background(Color.canvas.ignoresSafeArea())
        .task {
            for i in 1...rows.count {
                try? await Task.sleep(for: .seconds(0.7))
                withAnimation(.bouncy) { shown = i }
            }
            try? await Task.sleep(for: .seconds(1.6))
            if !Task.isCancelled { onDone() }
        }
    }
}
