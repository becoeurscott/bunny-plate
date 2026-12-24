import SwiftUI

/// Who you are and what your plan is made from, at a glance. Each part opens its own small page.
struct ProfileView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var cloud: CloudBackup
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var planStale = false
    @State private var planFailed = false
    /// The answers the plan was made with.
    @State private var snapshot: Profile?

    private var largeText: Bool { textSize.isAccessibilitySize }
    private var profile: Profile { store.profile }
    private var unit: Units { profile.unit }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    numbers
                    SectionTitle("What your plan is made from").padding(.top, 10)
                    parts
                    SectionTitle("The app").padding(.top, 10)
                    app
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .joyBackground(.sky)
            .safeAreaInset(edge: .bottom, spacing: 0) { updateBar }
            // Keeps the clock readable when the page scrolls under it.
            .overlay(alignment: .top) {
                LinearGradient(colors: [.sky, .sky.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 14)
                    .background(alignment: .bottom) { Color.sky.frame(height: 200).offset(y: -14) }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Color.ink)
            .navigationTitle("Profile")
            .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear { if !planStale { snapshot = profile } }
        .onChange(of: profile) { compare() }
        .alert("Your plan stayed the same", isPresented: $planFailed) { Button("OK") {} } message: {
            Text("Too few recipes fit these answers. Try fewer limits under Food or Kitchen and budget.")
        }
    }

    /// A name, a switch of units or a store changes nothing about the plan. Neither does a change made on another tab.
    private func compare() {
        guard var before = snapshot, store.tab == .profile else { return }
        before.name = profile.name
        before.units = profile.units
        before.zip = profile.zip
        before.shop = profile.shop
        planStale = profile != before
    }

    /// Shown on every page that can change the plan, so nobody has to go looking for it.
    private var updateBar: some View {
        VStack(spacing: 0) {
            if planStale {
                VStack(spacing: 8) {
                    Button("Update my plan") {
                        guard store.applyProfileChanges() else { planFailed = true; return }
                        snapshot = profile
                        planStale = false
                    }
                    .buttonStyle(.primary)
                    Text("Your answers changed. Days you've done stay.").font(.footnote).foregroundStyle(Color.ink.opacity(0.7))
                }
                .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 10)
                .background(.regularMaterial)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: planStale)
    }

    // MARK: At a glance

    private var header: some View {
        HStack(alignment: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(profile.name.isEmpty ? "Hello" : profile.name)
                    .font(.system(size: 52, weight: .black, design: .rounded))
                    .tracking(-1.5)
                    .lineLimit(1).minimumScaleFactor(0.4)
                    .accessibilityAddTraits(.isHeader)
                Label(profile.goal.label, systemImage: profile.goal.symbol)
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.bottom, 24)
            Spacer(minLength: 0)
            SproutView(size: 160)
        }
        .padding(.leading, 4)
        // Sprout stands on the card below.
        .padding(.bottom, -22)
        .zIndex(1)
    }

    private var numbers: some View {
        let t = store.targets
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text(t.calories.formatted()).font(.system(size: 44, weight: .black, design: .rounded)).monospacedDigit().contentTransition(.numericText())
                Text("kcal a day").font(.system(.headline, design: .rounded))
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            .accessibilityElement(children: .combine)
            ViewThatFits {
                HStack(spacing: 18) { grams(t) }
                VStack(alignment: .leading, spacing: 4) { grams(t) }
            }
            Text("An estimate (Mifflin-St Jeor equation), not medical advice.").font(.caption).foregroundStyle(Color.ink.opacity(0.7))
        }
        .animation(.snappy, value: t)
        .joyCard(Color(hex: 0xFFC98A), padding: 18)
    }

    @ViewBuilder private func grams(_ t: Targets) -> some View {
        ForEach([("Protein", t.protein), ("Carbs", t.carbs), ("Fat", t.fat)], id: \.0) { name, amount in
            (Text("\(amount) g ").font(.system(.subheadline, design: .rounded, weight: .heavy)) + Text(name).font(.subheadline))
                .monospacedDigit().lineLimit(1)
        }
    }

    // MARK: Parts of the plan

    private var parts: some View {
        // Two by two, or one under the other when the text is very large.
        let pair = largeText ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        return VStack(spacing: 12) {
            pair {
                part("Goal", "target", .peach, unit.weight(profile.targetWeightKg), "Train \(profile.trainingDays) \(profile.trainingDays == 1 ? "day" : "days") a week") { GoalPage() }
                part("Body", "figure", .lilac, unit.weight(profile.weightKg), "\(profile.age) years, \(unit.height(profile.heightCm))") { BodyPage() }
            }
            pair {
                part("Food", "fork.knife", .mint, profile.diet.label, allergies) { FoodPage() }
                part("Kitchen and budget", "frying.pan.fill", .butter, "\(profile.weeklyBudget.money) a week", profile.style.label) { KitchenPage() }
            }
        }
    }

    private var allergies: String {
        let names = Allergen.allCases.filter(profile.allergies.contains).map { $0.label.lowercased() }
        return names.isEmpty ? "No allergies" : "No " + names.formatted(.list(type: .or))
    }

    private func part<Page: View>(_ title: String, _ symbol: String, _ tint: Color, _ main: String, _ detail: String, @ViewBuilder page: @escaping () -> Page) -> some View {
        NavigationLink {
            page().scrollContentBackground(.hidden).joyBackground(tint)
                .safeAreaInset(edge: .bottom, spacing: 0) { updateBar }
                .navigationTitle(title).toolbarTitleDisplayMode(.inline)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .top) {
                    Image(systemName: symbol).font(.title3.weight(.semibold)).frame(minHeight: 26)
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).opacity(0.45)
                }
                .accessibilityHidden(true)
                Spacer(minLength: 10)
                Text(title).font(.footnote.weight(.semibold)).opacity(0.75)
                Text(main).font(.system(.title3, design: .rounded, weight: .heavy)).lineLimit(largeText ? 3 : 1).minimumScaleFactor(0.7)
                Text(detail).font(.footnote).lineLimit(largeText ? 5 : 2)
            }
            .multilineTextAlignment(.leading)
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(tint, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(PressStyle())
    }

    // MARK: The app

    private var app: some View {
        VStack(spacing: 0) {
            row("Meal reminders", "bell.fill", store.reminders.on ? "On" : "Off") { RemindersView() }
            Divider().padding(.leading, 54)
            row("Learn about food", "book.fill") { LearnView() }
            Divider().padding(.leading, 54)
            row("Backup", "icloud.fill", cloud.isOn ? (cloud.problem == nil ? "On" : "Needs attention") : "Off", alert: cloud.problem != nil) {
                Form { YourDataSection() }.scrollContentBackground(.hidden).joyBackground(.sky).navigationTitle("Backup").toolbarTitleDisplayMode(.inline)
            }
            Divider().padding(.leading, 54)
            row("Settings and help", "gearshape.fill") { SettingsPage() }
        }
        .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func row<Page: View>(_ title: String, _ symbol: String, _ value: String? = nil, alert: Bool = false, @ViewBuilder page: @escaping () -> Page) -> some View {
        NavigationLink(destination: page) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.body.weight(.semibold)).dynamicTypeSize(...DynamicTypeSize.xLarge).frame(width: 24).accessibilityHidden(true)
                Text(title).font(.system(.body, design: .rounded, weight: .semibold))
                Spacer(minLength: 8)
                if let value { Text(value).font(.subheadline).foregroundStyle(alert ? Color(hex: 0xB3261E) : Color.ink.opacity(0.65)) }
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).opacity(0.35).accessibilityHidden(true)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

private struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// A name, its value in bold, and minus and plus.
private struct StepRow<V: Strideable>: View {
    let label: String
    let shown: String
    @Binding var value: V
    let range: ClosedRange<V>
    var step: V.Stride = 1

    var body: some View {
        Stepper(value: $value, in: range, step: step) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.subheadline).foregroundStyle(.secondary)
                Text(shown).font(.system(.title3, design: .rounded, weight: .heavy)).monospacedDigit()
            }
        }
        .padding(.vertical, 4)
    }
}

private extension AppStore {
    /// A weight in the person's own unit.
    func weight(_ path: WritableKeyPath<Profile, Double>) -> Binding<Double> {
        Binding(get: { self.profile.unit.fromKg(self.profile[keyPath: path]) }, set: { self.profile[keyPath: path] = self.profile.unit.toKg($0) })
    }
}

/// Choices with a line of explanation and a tick, instead of a hidden menu.
private struct PickRows<T: Choice>: View where T.AllCases: RandomAccessCollection {
    @Binding var selection: T
    var detail: ((T) -> String)?

    var body: some View {
        ForEach(T.allCases) { option in
            Button { selection = option } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(option.label).font(.body.weight(selection == option ? .semibold : .regular))
                        if let detail { Text(detail(option)).font(.footnote).foregroundStyle(.secondary) }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "checkmark").fontWeight(.bold).foregroundStyle(Color.brand).opacity(selection == option ? 1 : 0).accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .foregroundStyle(Color.ink)
            .accessibilityAddTraits(selection == option ? .isSelected : [])
        }
    }
}

private struct GoalPage: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let unit = store.profile.unit
        Form {
            Section("I want to") { PickRows(selection: $store.profile.goal) { $0.detail } }
            Section {
                StepRow(label: "Goal weight", shown: unit.weight(store.profile.targetWeightKg), value: store.weight(\.targetWeightKg), range: unit.weightRange, step: unit.weightStep)
                StepRow(label: "Training", shown: "\(store.profile.trainingDays) \(store.profile.trainingDays == 1 ? "day" : "days") a week", value: $store.profile.trainingDays, range: 0...7)
            }
            Section("On a normal day") { PickRows(selection: $store.profile.activity) }
        }
    }
}

private struct BodyPage: View {
    @EnvironmentObject private var store: AppStore

    /// Whole inches or whole centimetres.
    private var height: Binding<Double> {
        store.profile.unit == .us ? Binding(get: { (store.profile.heightCm / 2.54).rounded() }, set: { store.profile.heightCm = $0 * 2.54 }) : $store.profile.heightCm
    }

    var body: some View {
        let unit = store.profile.unit
        Form {
            Section("First name") { TextField("First name", text: $store.profile.name) }
            Section {
                StepRow(label: "Weight", shown: unit.weight(store.profile.weightKg), value: store.weight(\.weightKg), range: unit.weightRange, step: unit.weightStep)
                StepRow(label: "Height", shown: unit.height(store.profile.heightCm), value: height, range: unit == .us ? 51...87 : 130...220)
                StepRow(label: "Age", shown: "\(store.profile.age)", value: $store.profile.age, range: 18...90)
            }
            Section("Show weight and height in") {
                Picker("Units", selection: Binding(get: { store.profile.unit }, set: { store.profile.units = $0 })) {
                    ForEach(Units.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            }
        }
    }
}

private struct FoodPage: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        Form {
            Section("I eat") { PickRows(selection: $store.profile.diet) }
            Section {
                ToggleRows(selection: $store.profile.allergies)
            } header: { Text("Allergies") } footer: { Text("Recipes containing these are never suggested.") }
            Section {
                TextField("For example mushrooms, olives", text: $store.profile.dislikes).autocorrectionDisabled().accessibilityLabel("Food I don't like")
            } header: { Text("I don't like") } footer: { Text("Put a comma between foods.") }
            Section { StepRow(label: "Meals per day", shown: "\(store.profile.mealsPerDay)", value: $store.profile.mealsPerDay, range: 2...5) }
        }
    }
}

private struct KitchenPage: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        Form {
            Section { StepRow(label: "Weekly budget", shown: store.profile.weeklyBudget.money, value: $store.profile.weeklyBudget, range: 25...300, step: 5) }
            Section("How I cook") {
                PickRows(selection: Binding(get: { store.profile.style }, set: { store.profile.cookStyle = $0 })) { $0.detail }
            }
            Section {
                Picker("My style", selection: Binding(get: { store.profile.persona }, set: { p in
                    store.profile.persona = p
                    if let p { store.profile.cookStyle = p.defaultStyle }
                })) {
                    if store.profile.persona == nil { Text("Not set").tag(Persona?.none) }
                    ForEach(Persona.allCases) { Text($0.short).tag(Persona?.some($0)) }
                }
            } footer: { Text("Changes your Home screen, Sprout and how you cook.") }
            Section {
                ToggleRows(selection: $store.profile.equipment)
            } header: { Text("My equipment") } footer: { Text("Recipes only use what you have.") }
        }
    }
}

private struct SettingsPage: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var cloud: CloudBackup
    @State private var managing = false
    @State private var confirmReset = false

    var body: some View {
        Form {
            Section {
                Toggle("Sprout says hello when I open the app", isOn: Binding(get: { !store.quietStart }, set: { store.quietStart = !$0 }))
                Button("Manage subscription") { managing = true }
                    .manageSubscriptionsSheet(isPresented: $managing)
            }
            Section {
                Link("Help and support", destination: URL(string: "https://bunnyplate.ebenezerdreamstudio.com/support.html")!)
                Link("Privacy policy", destination: URL(string: "https://bunnyplate.ebenezerdreamstudio.com/privacy.html")!)
            }
            Section {
                Button("Reset app and start over", role: .destructive) { confirmReset = true }
                    .confirmationDialog("Erase everything?", isPresented: $confirmReset, titleVisibility: .visible) {
                        Button("Erase and start over", role: .destructive) { cloud.turnOff(); store.resetEverything() }
                    } message: {
                        Text("This deletes your profile, plan, pantry and progress from this device. It cannot be undone.")
                    }
            } footer: {
                Text("Deletes everything from this iPhone. Your iCloud backup and backup files stay.")
            }
        }
        .scrollContentBackground(.hidden)
        .joyBackground(.sky)
        .navigationTitle("Settings and help")
        .toolbarTitleDisplayMode(.inline)
    }
}

private struct ToggleRows<T: Choice>: View where T.AllCases: RandomAccessCollection {
    @Binding var selection: Set<T>

    var body: some View {
        ForEach(T.allCases) { option in
            Toggle(option.label, isOn: Binding(
                get: { selection.contains(option) },
                set: { on in
                    if on { selection.insert(option) } else { selection.remove(option) }
                }))
        }
    }
}
