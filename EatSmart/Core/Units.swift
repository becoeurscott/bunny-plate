import Foundation

/// How body weight and height are shown and typed. Everything is stored in kg and cm.
enum Units: String, Choice {
    case us, metric
    var label: String { self == .us ? "Pounds, feet" : "Kilos, cm" }

    /// What the phone's region uses.
    static var local: Units { Locale.current.measurementSystem == .us ? .us : .metric }

    static let kgPerPound = 0.45359237
    var weightUnit: String { self == .us ? "lb" : "kg" }
    var weightStep: Double { self == .us ? 1 : 0.5 }
    /// 40 to 200 kg.
    var weightRange: ClosedRange<Double> { self == .us ? 89...440 : 40...200 }

    func fromKg(_ kg: Double) -> Double { ((self == .us ? kg / Self.kgPerPound : kg) * 10).rounded() / 10 }
    func toKg(_ value: Double) -> Double { self == .us ? value * Self.kgPerPound : value }
    func weight(_ kg: Double) -> String { "\(fromKg(kg).clean) \(weightUnit)" }
    /// A weekly change, such as "1 lb" or "0.4 kg".
    func pace(_ kg: Double) -> String { "\(max(fromKg(kg), 0.1).clean) \(weightUnit)" }
    /// The nearest whole number in this unit, for suggested weights.
    func whole(_ kg: Double) -> Double { toKg(fromKg(kg).rounded()) }

    /// "0.4 mi" or "0.6 km".
    func distance(_ meters: Double) -> String { String(format: "%.1f ", meters / (self == .us ? 1609.344 : 1000)) + (self == .us ? "mi" : "km") }

    func height(_ cm: Double) -> String {
        guard self == .us else { return "\(cm.rounded().clean) cm" }
        let (feet, inches) = Self.feetAndInches(cm)
        return "\(feet) ft \(inches) in"
    }
    static func feetAndInches(_ cm: Double) -> (Int, Int) {
        let total = Int((cm / 2.54).rounded())
        return (total / 12, total % 12)
    }
    static func cm(feet: Int, inches: Int) -> Double { Double(feet * 12 + inches) * 2.54 }
}
