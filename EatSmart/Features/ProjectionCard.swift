import SwiftUI

/// An animated look ahead: the weight, week by week, if the plan is followed.
/// Only for people whose goal has a weight and a timeline.
struct ProjectionCard: View {
    let projection: Projection
    let unit: Units
    /// The day of the first bar.
    let from: Date
    /// During setup: only today and the end, before the month-by-month picture.
    var firstLook = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var grown = false

    private var end: Date { day(projection.weeks * 7 - 1) } // the same last day as the plan
    private var last: String { unit.weight(projection.last) }
    private var headline: String {
        let change = projection.last - projection.weights[0], when = end.formatted(.dateTime.day().month(.wide))
        return firstLook ? "\(unit.weight(abs(change))) \(change < 0 ? "lighter" : "gained") around \(when)" : "\(last) around \(when)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(firstLook ? "Your future could look like this" : "Where your plan can take you").font(.subheadline.weight(.semibold)).opacity(0.75)
                    Text(headline)
                        .font(.system(.title2, design: .rounded, weight: .heavy))
                    if !projection.reachesGoal { Text("Your first year, on the way to \(unit.weight(projection.target)).").font(.footnote).opacity(0.75) }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Where your plan can take you: from \(unit.weight(projection.weights[0])) now to about \(last) around \(end.formatted(date: .long, time: .omitted)), if you follow the plan.")
                Spacer(minLength: 0)
                if !reduceMotion {
                    Button(action: play) {
                        Image(systemName: "arrow.counterclockwise").font(.headline).frame(width: 44, height: 44).background(.white.opacity(0.7), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Play again")
                }
            }
            bars.accessibilityHidden(true) // the sentence above says it
            Text("An estimate if you follow the plan, not a promise. Real weight goes up and down along the way.").font(.footnote).opacity(0.75)
        }
        .foregroundStyle(Color.ink)
        .joyCard(.mint, padding: 18)
        .onAppear(perform: play)
        .onChange(of: projection) { play() }
    }

    private func day(_ n: Int) -> Date { Calendar.current.date(byAdding: .day, value: n, to: from) ?? from }
    private func short(_ d: Date) -> String { d.formatted(.dateTime.day().month(.abbreviated)) }

    /// One bar about every month. They rise one after another, and the goal comes last.
    private var bars: some View {
        let stops = firstLook ? [0, projection.weeks] : projection.stops
        return HStack(alignment: .bottom, spacing: firstLook ? 24 : 8) {
            ForEach(Array(stops.enumerated()), id: \.offset) { i, week in
                let isLast = i == stops.count - 1
                let motion: Animation? = grown && !reduceMotion ? .bouncy(duration: 0.7).delay(0.4 + 0.3 * Double(i)) : nil
                VStack(spacing: 6) {
                    VStack(spacing: 4) {
                        if isLast { Image(systemName: projection.reachesGoal ? "flag.checkered" : "arrow.right").font(.headline) }
                        Text(unit.fromKg(projection.weights[week]).clean)
                            .font(.system(isLast ? .headline : .subheadline, design: .rounded, weight: .heavy)).monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .opacity(grown ? 1 : 0)
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isLast ? Color.carrot : Color.brand.opacity(0.45 + 0.4 * Double(i) / Double(stops.count)))
                        .frame(height: grown ? height(week) : 0)
                    Text(i == 0 ? "Today" : short(day(week * 7 - 1))).font(.caption.weight(.semibold)).opacity(0.75)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                .frame(maxWidth: .infinity)
                .animation(motion, value: grown)
            }
        }
        .frame(height: 225, alignment: .bottom)
    }

    /// The lowest weight still gets a good-sized bar: the bars compare the weights, they don't start at zero.
    private func height(_ week: Int) -> CGFloat {
        let low = projection.weights.min()!, high = projection.weights.max()!
        // With only two bars the gap would look far bigger than it is, so keep it small.
        let base: CGFloat = firstLook ? 110 : 60
        return base + (145 - base) * (projection.weights[week] - low) / max(high - low, 0.1)
    }

    private func play() {
        grown = false
        DispatchQueue.main.async { grown = true }
    }
}
