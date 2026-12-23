import SwiftUI

/// The journey: how long the plan runs, one day opening at a time, and free choice at every meal.
struct PlanView: View {
    @EnvironmentObject private var store: AppStore
    @State private var picked: Int?
    @State private var confirmRefresh = false

    private var selected: Int { min(picked ?? store.todayIndex, max(store.programDays - 1, 0)) }

    var body: some View {
        NavigationStack {
            ScrollView {
                if store.plan.isEmpty {
                    ContentUnavailableView {
                        Label("No plan yet", systemImage: "calendar.badge.plus")
                    } description: {
                        Text("We'll work out how long your goal takes and suggest meals for each day.")
                    } actions: {
                        Button("Create my plan") { store.generatePlan() }.buttonStyle(.borderedProminent)
                    }
                    .padding(.top, 60)
                } else {
                    VStack(spacing: 14) {
                        if store.programFinished {
                            FinishedCard { picked = nil }
                        } else {
                            NavigationLink { JourneyView(picked: $picked) } label: { ProgramCard() }
                                .buttonStyle(.plain)
                        }
                        if store.profile.persona == nil { PersonaPrompt() }
                        WeekStrip(selected: selected) { picked = $0 }
                        dayContent
                    }
                    .padding(16)
                }
            }
            .joyBackground(.lilac)
            .navigationTitle("My Plan")
            .toolbar {
                if !store.plan.isEmpty && !store.programFinished {
                    Button { confirmRefresh = true } label: { Label("New ideas this week", systemImage: "arrow.clockwise") }
                }
            }
            .confirmationDialog("Want new ideas?", isPresented: $confirmRefresh, titleVisibility: .visible) {
                Button("Suggest new meals") { store.refreshWeek() }
            } message: {
                Text("This changes the suggestions for the rest of this week. Your shopping list and meals you've already had stay.")
            }
        }
    }

    @ViewBuilder
    private var dayContent: some View {
        if !store.isUnlocked(selected) {
            LockedCard(day: selected)
        } else if let day = store.plan.first(where: { $0.id == selected }) {
            VStack(alignment: .leading, spacing: 4) {
                Text(selected == store.todayIndex ? "Today's ideas" : "Day \(selected + 1)")
                    .font(.system(.title2, design: .rounded, weight: .heavy))
                Text("Sprout's suggestions, not rules. Pick what you fancy.")
                    .font(.subheadline).foregroundStyle(Color.ink.opacity(0.7))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6)

            if selected == store.todayIndex { BatchCard() }
            ForEach(day.meals) { MealChoiceCard(meal: $0, day: day.id) }
            if store.profile.showsMacros { DayTotals(day: day) }
            if selected == store.todayIndex { TreatCard() }

            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "lightbulb.fill").foregroundStyle(Color.carrot).accessibilityHidden(true)
                Text(ProgramEngine.tip(goal: store.profile.goal, day: selected)).font(.subheadline)
            }
            .foregroundStyle(Color.ink)
            .joyCard(.sky)
        }
    }
}

// MARK: Journey

struct ProgramCard: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let day = store.todayIndex
        let phase = ProgramEngine.phase(goal: store.profile.goal, day: day, total: store.programDays)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Label(store.profile.title(of: store.profile.goal), systemImage: store.profile.goal.symbol).font(.caption.weight(.heavy)).opacity(0.75)
                    (Text("Day \(day + 1)").font(.system(size: 38, weight: .heavy, design: .rounded))
                        + Text(" of \(store.programDays)").font(.system(.title3, design: .rounded, weight: .bold)))
                        .monospacedDigit()
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    if let end = store.programEnd {
                        Text("Until about \(end.formatted(.dateTime.day().month(.wide)))").font(.subheadline).opacity(0.75)
                    }
                }
                Spacer(minLength: 0)
                SproutClipView(.training, size: 120)
            }
            ProgressView(value: Double(day + 1), total: Double(max(store.programDays, 1))).tint(.ink)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Phase \(phase.number) of 3: \(phase.name)").font(.system(.subheadline, design: .rounded, weight: .heavy))
                    Text(phase.detail).font(.footnote).opacity(0.75).multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.subheadline.weight(.bold)).padding(.top, 2)
            }
        }
        .foregroundStyle(Color.ink)
        .joyCard(Color(hex: 0xB3ACF5), padding: 18)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows all days")
    }
}

struct FinishedCard: View {
    @EnvironmentObject private var store: AppStore
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            SproutView(size: 150, greet: .celebrate)
            Text("You made it!").font(.system(.title, design: .rounded, weight: .heavy))
            Text("All \(store.programDays) days are behind you. Update your weight in Profile, then start a new plan whenever you like.")
                .font(.subheadline).multilineTextAlignment(.center).opacity(0.8)
            Button("Start a new plan") {
                if store.generatePlan() { onRestart() }
            }
            .buttonStyle(.primary)
        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(Color.ink)
        .joyCard(.butter, padding: 18)
    }
}

/// One day: locked, open, today or finished.
struct DayBubble: View {
    @EnvironmentObject private var store: AppStore
    let day: Int
    var selected = false
    let action: () -> Void

    var body: some View {
        let open = store.isUnlocked(day), done = store.isComplete(day), today = day == store.todayIndex
        Button(action: action) {
            VStack(spacing: 5) {
                Text(store.date(ofDay: day).formatted(.dateTime.weekday(.narrow)))
                    .font(.caption2.weight(.bold)).foregroundStyle(Color.ink.opacity(0.6))
                ZStack {
                    Circle().fill(done ? Color.carrot : today ? Color.ink : open ? Color(hex: 0xFFE08A) : Color.ink.opacity(0.08))
                    if done {
                        Image(systemName: "checkmark").font(.subheadline.weight(.heavy)).foregroundStyle(Color.ink)
                    } else if open {
                        Text("\(day + 1)").font(.system(.subheadline, design: .rounded, weight: .heavy))
                            .foregroundStyle(today ? .white : Color.ink).minimumScaleFactor(0.6)
                    } else {
                        Image(systemName: "lock.fill").font(.caption).foregroundStyle(Color.ink.opacity(0.45))
                    }
                }
                .frame(width: 40, height: 40)
                .overlay(Circle().stroke(selected ? Color.lavender : .clear, lineWidth: 3).padding(-4))
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Day \(day + 1), \(store.date(ofDay: day).formatted(.dateTime.weekday(.wide).day().month()))")
        .accessibilityValue(done ? "Finished" : today ? "Today" : open ? "Open" : "Locked")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct WeekRow: View {
    @EnvironmentObject private var store: AppStore
    let week: Int
    var selected: Int?
    let onPick: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(week * 7..<week * 7 + 7, id: \.self) { day in
                if day < store.programDays {
                    DayBubble(day: day, selected: day == selected) { onPick(day) }
                } else {
                    Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
                }
            }
        }
    }
}

struct WeekStrip: View {
    @EnvironmentObject private var store: AppStore
    let selected: Int
    let onPick: (Int) -> Void

    var body: some View {
        let week = selected / 7
        let weeks = (store.programDays + 6) / 7
        Card(padding: 12) {
            VStack(spacing: 8) {
                HStack {
                    arrow("chevron.left", "Previous week", enabled: week > 0) { onPick(week * 7 - 7) }
                    Spacer()
                    Text("Week \(week + 1) of \(weeks)").font(.system(.headline, design: .rounded))
                    Spacer()
                    arrow("chevron.right", "Next week", enabled: week + 1 < weeks) { onPick(week * 7 + 7) }
                }
                WeekRow(week: week, selected: selected, onPick: onPick)
            }
        }
    }

    private func arrow(_ symbol: String, _ label: String, enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.subheadline.weight(.bold)).foregroundStyle(Color.ink)
                .frame(width: 44, height: 36).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.25)
        .accessibilityLabel(label)
    }
}

struct LockedCard: View {
    @EnvironmentObject private var store: AppStore
    let day: Int

    var body: some View {
        let wait = day - store.todayIndex
        VStack(spacing: 10) {
            Image(systemName: "lock.fill").font(.largeTitle).foregroundStyle(Color.lavender)
            Text("Day \(day + 1) opens \(wait == 1 ? "tomorrow" : "in \(wait) days")")
                .font(.system(.title3, design: .rounded, weight: .heavy))
            Text("\(store.date(ofDay: day).formatted(.dateTime.weekday(.wide).day().month(.wide))). It opens by itself, even if you miss a day before it.")
                .font(.subheadline).multilineTextAlignment(.center).opacity(0.75)
        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(Color.ink)
        .joyCard(.white, padding: 28)
        .accessibilityElement(children: .combine)
    }
}

/// Every day of the plan, grouped in weeks.
struct JourneyView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Binding var picked: Int?

    var body: some View {
        let weeks = (store.programDays + 6) / 7
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(0..<weeks, id: \.self) { week in
                        let phase = ProgramEngine.phase(goal: store.profile.goal, day: week * 7, total: store.programDays)
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Week \(week + 1)").font(.system(.headline, design: .rounded))
                                Spacer()
                                Text(phase.name).font(.caption.weight(.bold)).opacity(0.75)
                            }
                            WeekRow(week: week) { day in
                                picked = day
                                dismiss()
                            }
                        }
                        .foregroundStyle(Color.ink)
                        .joyCard([Color.mint, .butter, .peach][phase.number - 1], padding: 14)
                        .id(week)
                    }
                }
                .padding(16)
            }
            .onAppear { proxy.scrollTo(store.todayIndex / 7, anchor: .center) }
        }
        .joyBackground(.lilac)
        .navigationTitle("All \(store.programDays) days")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: Meals

struct MealChoiceCard: View {
    @EnvironmentObject private var store: AppStore
    let meal: PlannedMeal
    let day: Int
    @State private var loggingOwn = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(meal.meal.label, systemImage: meal.meal.symbol).font(.system(.headline, design: .rounded))
                Spacer()
                if meal.done { Label("Done", systemImage: "checkmark.circle.fill").font(.subheadline.weight(.bold)).foregroundStyle(Color.brandDark) }
            }

            if let own = meal.own {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(own.name).font(.system(.title3, design: .rounded, weight: .bold))
                        Text("Your choice · about \(own.kcal) kcal · \(own.protein) g protein").font(.caption).opacity(0.75)
                    }
                    Spacer()
                    Button("Undo") { store.setOwn(meal, nil) }.font(.subheadline.weight(.bold)).frame(minHeight: 44)
                }
            } else {
                ideas
                HStack {
                    Stepper(value: Binding(get: { meal.servings }, set: { store.setServings(meal, $0) }), in: 0.5...4, step: 0.25) {
                        Text("\(meal.servings.clean) serving\(meal.servings == 1 ? "" : "s")" + (store.profile.showsMacros ? " · \(Int(store.macros(meal).kcal)) kcal" : "")).font(.subheadline)
                    }
                }
                if cooked, let r = SampleData.recipe(meal.recipeID) {
                    Label("Your box is ready. \(r.reheat)", systemImage: "microwave.fill")
                        .font(.subheadline.weight(.medium))
                        .joyCard(.white, padding: 12)
                }
                HStack(spacing: 8) {
                    if let r = SampleData.recipe(meal.recipeID) {
                        if !cooked {
                            NavigationLink { RecipeDetailView(recipe: r, servings: meal.servings) } label: {
                                pill(r.cook == 0 ? "Make it" : "Cook it", dark: true)
                            }
                        }
                    }
                    Button { withAnimation(.bouncy) { store.toggleDone(meal) } } label: {
                        pill(meal.done ? "Not yet" : "I had this", dark: false)
                    }
                }
                .buttonStyle(.plain)
                Button("I'd rather have something else") { loggingOwn = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .underline()
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
        }
        .foregroundStyle(Color.ink)
        .joyCard(meal.meal.tint, padding: 14)
        .sheet(isPresented: $loggingOwn) { OwnMealSheet(meal: meal) }
    }

    private var cooked: Bool { store.isCooked(meal, day: day) }

    private func fact(_ r: Recipe) -> String {
        switch store.profile.persona {
        case .saver: "\(r.costPerServing.money) · \(r.totalTime) min"
        case .solo, .busy: r.cook == 0 ? "\(r.totalTime) min · no cooking" : "\(r.totalTime) min · \(r.steps.count) steps"
        default: "\(r.totalTime) min · \(r.protein) g protein"
        }
    }

    private var ideas: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(store.options(for: meal)) { r in
                        idea(r).id(r.id)
                    }
                }
                .padding(3)
            }
            .onAppear { proxy.scrollTo(meal.recipeID, anchor: .leading) }
        }
    }

    private func idea(_ r: Recipe) -> some View {
        let on = r.id == meal.recipeID
        let extra = store.extraItems(for: r)
        return Button {
            withAnimation(.snappy) { store.replace(meal, with: r) }
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                FoodTile(emoji: r.emoji, photo: r.id, size: 122)
                    .overlay(alignment: .topTrailing) {
                        if on {
                            Image(systemName: "checkmark").font(.caption.weight(.heavy)).foregroundStyle(.white)
                                .frame(width: 26, height: 26).background(Color.ink, in: Circle()).padding(6)
                        }
                    }
                Text(r.title).font(.system(.subheadline, design: .rounded, weight: .bold))
                    .multilineTextAlignment(.leading).lineLimit(2, reservesSpace: true)
                Text(fact(r)).font(.caption2).opacity(0.75)
                Text(extra == 0 ? "On your list" : "\(extra) more to buy").font(.caption2.weight(.bold))
                    .foregroundStyle(extra == 0 ? Color.brandDark : Color.ink.opacity(0.75))
            }
            .frame(width: 122)
            .padding(8)
            .background(.white.opacity(on ? 1 : 0.5), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(on ? Color.ink : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private func pill(_ text: String, dark: Bool) -> some View {
        Text(text).font(.subheadline.weight(.bold))
            .foregroundStyle(dark ? .white : Color.ink)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(dark ? Color.ink : .white, in: Capsule())
            .contentShape(Capsule())
    }
}

struct OwnMealSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let meal: PlannedMeal
    @State private var name = ""
    @State private var kcal = 600
    @State private var protein = 25

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What did you have?", text: $name).submitLabel(.done)
                    Stepper("About \(kcal) kcal", value: $kcal, in: 0...2500, step: 50)
                    Stepper("About \(protein) g protein", value: $protein, in: 0...200, step: 5)
                } footer: {
                    Text("A rough guess is fine. It counts towards your day, and if the suggestion was on your shopping list, its ingredients come off.")
                }
            }
            .navigationTitle("Something else")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        store.setOwn(meal, OwnMeal(name: trimmed.isEmpty ? "My own \(meal.meal.label.lowercased())" : trimmed, kcal: kcal, protein: protein))
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear { kcal = Int((store.macros(meal).kcal / 50).rounded()) * 50 }
    }
}

struct DayTotals: View {
    @EnvironmentObject private var store: AppStore
    let day: PlanDay

    var body: some View {
        let t = store.targets
        let m = store.macros(day)
        let gap = m.kcal - Double(t.calories)
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("This adds up to \(Int(m.kcal)) kcal").font(.system(.headline, design: .rounded, weight: .heavy))
                    Spacer()
                    Text(abs(gap) < 120 ? "On target" : "\(Int(abs(gap))) \(gap > 0 ? "over" : "under")")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(abs(gap) < 120 ? Color.mint : .butter, in: Capsule())
                }
                HStack(spacing: 10) {
                    MacroTile(label: "Protein", value: m.protein, target: t.protein, color: .brand, tint: .mint)
                    MacroTile(label: "Carbs", value: m.carbs, target: t.carbs, color: .lavender, tint: .lilac)
                    MacroTile(label: "Fat", value: m.fat, target: t.fat, color: .carrot, tint: .butter)
                }
                if day.meals.contains(where: { $0.own != nil }) {
                    Text("Carbs and fat leave out meals you added yourself.").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}
