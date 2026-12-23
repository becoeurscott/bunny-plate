import SwiftUI

/// What matters today for this person's goal: where they are, and one helpful thing to do.
struct GoalCard: View {
    @EnvironmentObject private var store: AppStore

    private var goal: Goal { store.profile.goal }

    private var color: Color {
        switch goal {
        case .muscle: Color(hex: 0xFFB56B)
        case .fatLoss: Color(hex: 0xA9E3D0)
        case .recomp: Color(hex: 0xC9C3FA)
        case .performance: Color(hex: 0xFFDE7A)
        }
    }
    private var title: String {
        switch goal {
        case .muscle: "Growing stronger"
        case .fatLoss: "Lighter, step by step"
        case .recomp: "Same weight, fitter you"
        case .performance: "Ready to perform"
        }
    }
    private var message: String {
        let fiber = store.fiberToday
        switch goal {
        case .muscle: return "The trick is eating enough, every day. Bigger portions are already in your plan."
        case .fatLoss: return fiber >= 25 && !store.isFiberHigh ? "Today's meals have plenty of fibre, so they'll keep you full. Drink water with them." : "Eat all your meals. Skipping them only makes you hungrier later."
        case .recomp: return "The scale may not move, and that's fine. Protein and training do the work."
        case .performance: return "Carbs before training, food soon after. That's most of it."
        }
    }
    private var snackTitle: String {
        switch goal {
        case .muscle: "Add an energy snack"
        case .fatLoss: "Hungry? Add a filling snack"
        case .recomp: "Add a protein snack"
        case .performance: "Add a pre-training snack"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: goal.symbol).font(.title2.weight(.bold))
                    .frame(width: 48, height: 48).background(.white, in: Circle()).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(.title3, design: .rounded, weight: .heavy))
                    Text(message).font(.subheadline).opacity(0.8)
                }
            }
            if let journey = store.weightJourney { WeightTrack(journey: journey, unit: store.profile.unit) }
            if store.losingFast {
                Label("You're losing weight quite fast. Eat all your meals and add a snack. If it carries on, please talk to a doctor.", systemImage: "heart.text.square.fill")
                    .font(.subheadline.weight(.medium)).joyCard(.white, padding: 12)
            }
            if store.isFiberHigh {
                Label("Beans, lentils and oats keep this week inside your budget, so there's a lot of fibre. If your stomach isn't used to it, start with smaller portions and drink water. A bit more budget gives a lighter mix.", systemImage: "leaf.fill")
                    .font(.footnote).joyCard(.white, padding: 12)
            }
            snack
        }
        .foregroundStyle(Color.ink)
        .joyCard(color, padding: 18)
    }

    @ViewBuilder
    private var snack: some View {
        if let extra = store.extraSnack, let r = SampleData.recipe(extra.recipeID) {
            HStack(spacing: 12) {
                FoodTile(emoji: r.emoji, photo: r.id, size: 48)
                VStack(alignment: .leading, spacing: 1) {
                    Text(r.title).font(.system(.subheadline, design: .rounded, weight: .bold))
                    Text("Added to today").font(.caption).opacity(0.75)
                }
                Spacer(minLength: 0)
                if !extra.done {
                    Button("Remove") { withAnimation(.snappy) { store.removeExtraSnack() } }
                        .font(.subheadline.weight(.bold)).frame(minHeight: 44)
                }
            }
            .joyCard(.white, padding: 10)
        } else if store.suggestedSnack != nil {
            Button { withAnimation(.snappy) { store.addExtraSnack() } } label: {
                Label(snackTitle, systemImage: "plus")
                    .font(.system(.headline, design: .rounded)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50).background(Color.ink, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}

/// From the starting weight to the goal weight. Opens the place to log a new weight.
private struct WeightTrack: View {
    let journey: WeightJourney
    let unit: Units

    var body: some View {
        NavigationLink { ProgressScreen() } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(journey.reached ? "You reached your goal! 🎉" : "\(unit.weight(journey.toGo)) to go")
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                    Spacer()
                    Text("Log weight").font(.subheadline.weight(.bold)).underline()
                }
                ProgressView(value: journey.progress).tint(.ink)
                HStack {
                    Text(unit.weight(journey.start))
                    Spacer()
                    Text("now \(unit.weight(journey.now))").fontWeight(.bold)
                    Spacer()
                    Text(unit.weight(journey.target))
                }
                .font(.caption)
                if journey.wrongWay { Text("Weight goes up and down. Look at the weeks, not the days.").font(.caption).opacity(0.8) }
            }
            .foregroundStyle(Color.ink)
            .joyCard(.white, padding: 14)
        }
        .buttonStyle(.plain)
    }
}
