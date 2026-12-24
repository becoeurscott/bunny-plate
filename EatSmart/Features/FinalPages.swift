import SwiftUI

// The last pages of setup, after the plan is ready and before the paywall.

/// The whole journey: the weight month by month when there is one, and the dates of each part of the plan.
struct FinalProjectionContent: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let ahead = NutritionEngine.projection(for: store.profile), start = store.date(ofDay: store.todayIndex)
        VStack(spacing: 18) {
            Text("This is where you're heading, \(store.profile.name).")
                .font(.system(.title, design: .rounded, weight: .heavy)).foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .padding(.top, 8)
            if let ahead { ProjectionCard(projection: ahead, unit: store.profile.unit, from: start) }
            Roadmap(goal: store.profile.goal, days: store.programDays, projection: ahead, unit: store.profile.unit, from: start)
            HStack(spacing: 8) {
                StatTile(value: "\(store.programDays)", label: "days", tint: .butter)
                StatTile(value: "\(store.profile.mealsPerDay)", label: "meals a day", tint: .peach)
                StatTile(value: store.profile.weeklyBudget.money, label: "a week", tint: .lilac)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// The parts of the plan with their dates. The stops light up one after another.
private struct Roadmap: View {
    let goal: Goal
    let days: Int
    let projection: Projection?
    let unit: Units
    let from: Date
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lit = false

    /// A small goal can be reached before the plan's shortest length, 28 days.
    private var atGoal: Bool { projection.map { $0.reachesGoal && $0.weeks * 7 >= days } ?? false }

    private struct Stop { var day: Int; var name: String }
    private var stops: [Stop] {
        (0..<3).map { i in
            let day = (days * i + 2) / 3
            return Stop(day: day, name: ProgramEngine.phase(goal: goal, day: day, total: days).name)
        } + [Stop(day: max(days - 1, 0), name: atGoal ? "Your goal" : "Time for your next plan")]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Your road there").font(.system(.headline, design: .rounded)).padding(.bottom, 12)
            ForEach(Array(stops.enumerated()), id: \.offset) { i, stop in
                let last = i == stops.count - 1
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 0) {
                        Image(systemName: last ? "flag.checkered" : "\(i + 1).circle.fill").font(last ? .headline : .title2)
                            .foregroundStyle(last ? .white : Color.brand)
                            .frame(width: 36, height: 36).background(last ? Color.carrot : .mint, in: Circle())
                            .scaleEffect(lit ? 1 : 0.4)
                        if !last {
                            Capsule().fill(Color.brand.opacity(0.35)).frame(width: 4).frame(minHeight: 22, maxHeight: .infinity)
                                .scaleEffect(y: lit ? 1 : 0, anchor: .top)
                        }
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(stop.name).font(.system(.subheadline, design: .rounded, weight: .bold))
                        Text(i == 0 ? "From today" : date(stop.day)).font(.footnote).opacity(0.75)
                    }
                    .padding(.bottom, last ? 0 : 14)
                    Spacer(minLength: 0)
                    if let weight = weight(stop.day, last: last) {
                        Text(weight).font(.system(.subheadline, design: .rounded, weight: .heavy)).monospacedDigit()
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .opacity(lit ? 1 : 0)
                .animation(lit && !reduceMotion ? .bouncy(duration: 0.6).delay(0.5 + 0.35 * Double(i)) : nil, value: lit)
                .accessibilityElement(children: .combine)
            }
        }
        .foregroundStyle(Color.ink)
        .joyCard(.white, padding: 18)
        .onAppear { DispatchQueue.main.async { lit = true } }
    }

    private func date(_ day: Int) -> String {
        (Calendar.current.date(byAdding: .day, value: day, to: from) ?? from).formatted(.dateTime.day().month(.wide))
    }

    private func weight(_ day: Int, last: Bool) -> String? {
        projection.map { unit.weight(last ? $0.last : $0.weights[min(day / 7, $0.weeks)]) }
    }
}

/// How many people use the app, and their reviews scrolling by on their own.
struct TestimonialsContent: View {
    let community: Community

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if community.userCount > 0 { UserCount(count: community.userCount) }
            if !community.reviews.isEmpty { ReviewReel(reviews: community.reviews) }
        }
        .foregroundStyle(Color.ink)
    }
}

/// The number rolls up from zero.
private struct UserCount: View {
    let count: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0

    var body: some View {
        VStack(spacing: 2) {
            Text("We're at").font(.system(.headline, design: .rounded)).opacity(0.75)
            Text("\(Community.short(shown)) \(count == 1 ? "user" : "users")")
                .font(.system(size: 46, weight: .heavy, design: .rounded)).monospacedDigit()
                .minimumScaleFactor(0.5).lineLimit(1)
                .contentTransition(reduceMotion ? .identity : .numericText(value: Double(shown)))
        }
        .frame(maxWidth: .infinity)
        .joyCard(.peach, padding: 18)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("We're at \(Community.short(count)) \(count == 1 ? "user" : "users")")
        .task(id: count) {
            guard !reduceMotion else { shown = count; return }
            // Counts up in steps, slowing down towards the real number.
            for i in 1...20 {
                try? await Task.sleep(for: .milliseconds(35 + i * 3))
                guard !Task.isCancelled else { return }
                let left = 1 - Double(i) / 20
                withAnimation(.snappy(duration: 0.2)) { shown = i == 20 ? count : Int(Double(count) * (1 - left * left * left)) }
            }
        }
    }
}

/// Reviews move up one at a time: the top one fades out, the next one comes in from below.
/// With Reduce Motion or VoiceOver they are a plain list instead.
private struct ReviewReel: View {
    let reviews: [UserReview]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var first = 0
    @State private var entered = 0
    @State private var paused = false

    private var still: Bool { reduceMotion || voiceOver }
    /// One fewer than there are, so the same review is never on screen twice.
    private var room: Int { min(3, max(reviews.count - 1, 1)) }
    private var moves: Bool { !still && reviews.count > 1 }
    private var visible: [Int] { still ? Array(reviews.indices) : Array(first..<(first + min(entered, room))) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("What people say").font(.system(.title, design: .rounded, weight: .heavy))
                Spacer(minLength: 0)
                if moves {
                    Button { paused.toggle() } label: {
                        Image(systemName: paused ? "play.fill" : "pause.fill").font(.headline).frame(width: 44, height: 44).background(.white.opacity(0.7), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(paused ? "Play" : "Pause")
                }
            }
            ForEach(visible, id: \.self) { i in
                ReviewCard(review: reviews[i % reviews.count], tint: [Color.white, .butter, .mint][i % 3])
                    .transition(still ? .identity : .asymmetric(
                        insertion: .offset(y: 90).combined(with: .scale(scale: 0.9)).combined(with: .opacity),
                        removal: .offset(y: -90).combined(with: .scale(scale: 0.9)).combined(with: .opacity)))
            }
        }
        .task(id: "\(paused) \(still) \(reviews.count)") {
            guard !still, !paused else { return }
            while entered < room {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled else { return }
                withAnimation(.bouncy(duration: 0.6)) { entered += 1 }
            }
            while moves {
                try? await Task.sleep(for: .seconds(3))
                guard !Task.isCancelled else { return }
                withAnimation(.smooth(duration: 0.8)) { first += 1 }
            }
        }
    }
}

private struct ReviewCard: View {
    let review: UserReview
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 3) {
                ForEach(0..<5, id: \.self) { Image(systemName: $0 < review.stars ? "star.fill" : "star") }
            }
            .font(.subheadline).foregroundStyle(Color.carrot)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(review.stars) out of 5 stars")
            Text("“\(review.text)”").font(.system(.body, design: .rounded, weight: .medium))
            VStack(alignment: .leading, spacing: 1) {
                Text(review.name).font(.subheadline.weight(.bold))
                Text(review.source).font(.caption).opacity(0.75)
            }
        }
        .joyCard(tint, padding: 18)
        .accessibilityElement(children: .combine)
    }
}
