import Foundation

/// Ingredient amounts as people cook and shop. Recipes are stored in grams, millilitres, spoons and pieces.
extension Units {
    /// Grams in one US cup, for foods Americans measure by volume. Rounded kitchen values.
    static let gramsPerCup: [String: Double] = [
        "Rolled oats": 90, "Rice": 185, "Greek yogurt": 245, "Frozen berries": 140, "Spinach": 30,
        "Red lentils": 190, "Cottage cheese": 225, "Hummus": 245,
    ]
    static let mlPerCup = 236.6, gramsPerOunce = 28.35, ouncesPerPound = 16.0

    /// For cooking: the closest amount that is easy to measure.
    func recipeAmount(_ qty: Double, _ unit: String, of name: String) -> String {
        guard qty > 0 else { return "0 \(unit)" }
        if self == .us {
            if unit == "ml" { return Self.cups(qty / Self.mlPerCup) }
            if unit == "g" {
                if let cup = Self.gramsPerCup[name] { return Self.cups(qty / cup) }
                let oz = qty / Self.gramsPerOunce
                if oz < 3 { return "\(Self.fraction(max((oz * 4).rounded() / 4, 0.25))) oz" }
                if oz < Self.ouncesPerPound - 0.25 { return "\(Self.fraction(max((oz * 2).rounded() / 2, 0.5))) oz" }
                return "\(Self.fraction((oz / 16 * 8).rounded() / 8)) lb"
            }
        }
        if unit == "g" || unit == "ml" { return "\(Int(max(qty < 50 ? qty.rounded() : (qty / 5).rounded() * 5, 1))) \(unit)" }
        let n = max((qty * 4).rounded() / 4, 0.25)
        return Self.counted(n, unit)
    }

    /// For the shop: always enough, in sizes a shop uses.
    func shopAmount(_ qty: Double, _ unit: String) -> String {
        // A hair of tolerance, so 2.0000001 cans doesn't become 3.
        func up(_ x: Double) -> Double { (x - 0.001).rounded(.up) }
        guard qty > 0 else { return "0 \(unit)" }
        switch (self, unit) {
        case (.us, "g"):
            let oz = qty / Self.gramsPerOunce
            return up(oz) < 16 ? "\(Int(up(oz))) oz" : "\(Self.fraction(up(oz / 16 * 4) / 4)) lb"
        case (.us, "ml"):
            let oz = qty / 29.574
            if up(oz) <= 16 { return "\(Int(up(oz))) fl oz" }
            let quarts = up(oz / 32 * 2) / 2
            return "\(Self.fraction(quarts)) quart\(quarts > 1 ? "s" : "")"
        case (.us, "tbsp") where qty >= 8:
            let n = up(qty / 16 * 4) / 4
            return "\(Self.fraction(n)) cup\(n > 1 ? "s" : "")"
        case (_, "g"), (_, "ml"):
            let n = up(qty / 10) * 10
            return n < 1000 ? "\(Int(n)) \(unit)" : "\((up(n / 100) / 10).clean) \(unit == "g" ? "kg" : "litres")"
        default:
            return Self.counted(up(qty), unit)
        }
    }

    private static func counted(_ n: Double, _ unit: String) -> String {
        guard !unit.isEmpty else { return fraction(n) }
        let one = unit.hasSuffix("s") && n <= 1 ? String(unit.dropLast()) : unit
        return "\(fraction(n)) \(one)"
    }

    /// Cups in quarters and thirds, or spoons when it is less than a quarter cup.
    private static func cups(_ cups: Double) -> String {
        if cups < 0.22 {
            let tbsp = cups * 16
            if tbsp < 0.9 { return "\(fraction(max((tbsp * 3 * 2).rounded() / 2, 0.5))) tsp" }
            return "\(fraction((tbsp * 2).rounded() / 2)) tbsp"
        }
        let whole = cups.rounded(.down)
        let rest = cups - whole
        let fine: [Double] = [0, 0.25, 1.0 / 3.0, 0.5, 2.0 / 3.0, 0.75, 1]
        let coarse: [Double] = [0, 0.5, 1]
        var part = 0.0
        for step in cups < 4 ? fine : coarse where abs(step - rest) < abs(part - rest) { part = step }
        let n = whole + part
        // When no single cup size is close enough, add spoons: ⅓ cup + 1 tbsp.
        if cups < 1, abs(n - cups) / cups > 0.1 {
            let base = fine.last { $0 > 0 && $0 <= cups } ?? 0.25
            let spoons = ((cups - base) * 16 * 2).rounded() / 2
            if spoons >= 0.5 { return "\(fraction(base)) cup + \(fraction(spoons)) tbsp" }
        }
        return "\(fraction(n)) cup\(n > 1 ? "s" : "")"
    }

    /// 1.5 becomes 1½.
    static func fraction(_ n: Double) -> String {
        let whole = Int(n + 0.001), part = n - Double(whole)
        let marks: [(Double, String)] = [(0.125, "⅛"), (0.25, "¼"), (1.0 / 3, "⅓"), (0.375, "⅜"), (0.5, "½"), (0.625, "⅝"), (2.0 / 3, "⅔"), (0.75, "¾"), (0.875, "⅞")]
        guard let mark = marks.first(where: { abs($0.0 - part) < 0.01 })?.1 else { return part < 0.01 ? "\(whole)" : n.clean }
        return whole == 0 ? mark : "\(whole)\(mark)"
    }
}
