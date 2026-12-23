import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var store: AppStore
    @State private var confirmReset = false
    @State private var planStale = false
    @State private var snapshot = Profile()

    private var unit: Units { store.profile.unit }
    private func weight(_ path: WritableKeyPath<Profile, Double>) -> Binding<Double> {
        Binding(get: { unit.fromKg(store.profile[keyPath: path]) }, set: { store.profile[keyPath: path] = unit.toKg($0) })
    }
    /// Whole inches or whole centimetres.
    private var height: Binding<Double> {
        unit == .us ? Binding(get: { (store.profile.heightCm / 2.54).rounded() }, set: { store.profile.heightCm = $0 * 2.54 }) : $store.profile.heightCm
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 14) {
                        HStack(spacing: 6) {
                            SproutView(size: 110)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(store.profile.name)
                                    .font(.system(.title, design: .rounded, weight: .heavy))
                                    .lineLimit(1).minimumScaleFactor(0.6)
                                Label(store.profile.goal.label, systemImage: store.profile.goal.symbol)
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(.white.opacity(0.75), in: Capsule())
                            }
                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(Color.ink)
                        .joyCard(Color(hex: 0xFFC98A), padding: 12)

                        let t = store.targets
                        HStack(spacing: 8) {
                            StatTile(value: t.calories.formatted(), label: "kcal a day", tint: .peach)
                            StatTile(value: "\(t.protein) g", label: "Protein", tint: .mint)
                            StatTile(value: "\(t.carbs) g", label: "Carbs", tint: .lilac)
                            StatTile(value: "\(t.fat) g", label: "Fat", tint: .butter)
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } footer: {
                    Text("Estimates from the Mifflin-St Jeor equation. Not medical advice.")
                }

                Section {
                    Picker("I'm someone who…", selection: Binding(get: { store.profile.persona }, set: { p in
                        store.profile.persona = p
                        if let p { store.profile.cookStyle = p.defaultStyle }
                    })) {
                        if store.profile.persona == nil { Text("Not set").tag(Persona?.none) }
                        ForEach(Persona.allCases) { Text($0.short).tag(Persona?.some($0)) }
                    }
                    Picker("Cooking", selection: Binding(get: { store.profile.style }, set: { store.profile.cookStyle = $0 })) {
                        ForEach(CookStyle.allCases) { Text($0.label).tag($0) }
                    }
                    Toggle("Sprout says hello when I open the app", isOn: Binding(get: { !store.quietStart }, set: { store.quietStart = !$0 }))
                    NavigationLink { RemindersView() } label: {
                        LabeledContent("Meal reminders", value: store.reminders.on ? "On" : "Off")
                    }
                    NavigationLink("Learn about food") { LearnView() }
                } header: {
                    Label("Your style", systemImage: "heart.fill")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(Color(hex: 0xB3265F))
                        .textCase(nil)
                }

                Section {
                    TextField("First name", text: $store.profile.name)
                    Stepper("Age: \(store.profile.age)", value: $store.profile.age, in: 18...90)
                    Picker("Units", selection: Binding(get: { store.profile.unit }, set: { store.profile.units = $0 })) {
                        ForEach(Units.allCases) { Text($0.label).tag($0) }
                    }
                    Stepper("Height: \(unit.height(store.profile.heightCm))", value: height, in: unit == .us ? 51...87 : 130...220)
                    Stepper("Weight: \(unit.weight(store.profile.weightKg))", value: weight(\.weightKg), in: unit.weightRange, step: unit.weightStep)
                } header: {
                    Label("About you", systemImage: "person.fill")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(Color(hex: 0x5B50D6))
                        .textCase(nil)
                }

                Section {
                    Picker("Goal", selection: $store.profile.goal) {
                        ForEach(Goal.allCases) { Text($0.label).tag($0) }
                    }
                    Stepper("Goal weight: \(unit.weight(store.profile.targetWeightKg))", value: weight(\.targetWeightKg), in: unit.weightRange, step: unit.weightStep)
                    Stepper("Training: \(store.profile.trainingDays) days a week", value: $store.profile.trainingDays, in: 0...7)
                    Picker("Daily activity", selection: $store.profile.activity) {
                        ForEach(Activity.allCases) { Text($0.label).tag($0) }
                    }
                } header: {
                    Label("Goal", systemImage: "target")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(Color(hex: 0xB85A00))
                        .textCase(nil)
                }

                Section {
                    Picker("Diet", selection: $store.profile.diet) {
                        ForEach(Diet.allCases) { Text($0.label).tag($0) }
                    }
                    NavigationLink("Allergies") {
                        ToggleList(title: "Allergies", selection: $store.profile.allergies,
                                   footer: "Recipes containing these are never suggested.")
                    }
                    NavigationLink("Equipment") {
                        ToggleList(title: "Equipment", selection: $store.profile.equipment,
                                   footer: "Recipes only use what you have.")
                    }
                    TextField("Dislikes, separated by commas", text: $store.profile.dislikes).autocorrectionDisabled()
                    Stepper("Meals per day: \(store.profile.mealsPerDay)", value: $store.profile.mealsPerDay, in: 2...5)
                    Stepper("Weekly budget: \(store.profile.weeklyBudget.money)", value: $store.profile.weeklyBudget, in: 25...300, step: 5)
                } header: {
                    Label("Food", systemImage: "fork.knife")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(Color(hex: 0x185C40))
                        .textCase(nil)
                }

                if planStale {
                    Section {
                        Button("Update my plan") {
                            store.applyProfileChanges()
                            snapshot = store.profile
                            planStale = false
                        }
                    } footer: {
                        Text("Your answers changed. Update your meal ideas and, if needed, how long your plan lasts. Days you've done stay.")
                    }
                }

                YourDataSection()

                Section {
                    Link("Privacy policy", destination: URL(string: "https://bunnyplate.ebenezerdreamstudio.com/privacy.html")!)
                    Link("Help and support", destination: URL(string: "https://bunnyplate.ebenezerdreamstudio.com/support.html")!)
                }

                Section {
                    Button("Reset app and start over", role: .destructive) { confirmReset = true }
                } footer: {
                    Text("Deletes everything from this iPhone. Backups you saved yourself stay where you put them.")
                }
            }
            .scrollContentBackground(.hidden)
            .joyBackground(.sky)
            .navigationTitle("Profile")
            .onAppear { snapshot = store.profile }
            .onChange(of: store.profile) {
                // Switching units changes nothing about the plan.
                if store.profile.units != snapshot.units { snapshot.units = store.profile.units }
                planStale = store.profile != snapshot
            }
            .confirmationDialog("Erase everything?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Erase and start over", role: .destructive) { store.resetEverything() }
            } message: {
                Text("This deletes your profile, plan, pantry and progress from this device. It cannot be undone.")
            }
        }
    }
}

struct ToggleList<T: Choice>: View where T.AllCases: RandomAccessCollection {
    let title: String
    @Binding var selection: Set<T>
    let footer: String

    var body: some View {
        Form {
            Section {
                ForEach(T.allCases) { option in
                    Toggle(option.label, isOn: Binding(
                        get: { selection.contains(option) },
                        set: { on in
                            if on { selection.insert(option) } else { selection.remove(option) }
                        }))
                }
            } footer: {
                Text(footer)
            }
        }
        .navigationTitle(title)
    }
}
