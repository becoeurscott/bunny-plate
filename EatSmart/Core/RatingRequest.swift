import Foundation

/// Decides when to show Apple's "rate this app" pop-up: only after something went well, never early, and rarely.
/// Apple has the last word: it shows the pop-up at most three times a year, and never tells the app what was answered.
@MainActor
final class RatingRequest {
    /// Good moments, such as a finished day or a cooked recipe, before the first request.
    static let momentsNeeded = 3
    /// The third day of the plan, so the person has really used the app.
    static let firstDay = 2
    static let daysBetween = 120.0

    private let saved: UserDefaults
    private let version: String

    init(saved: UserDefaults? = nil, version: String? = nil) {
        var box = UserDefaults.standard
        #if DEBUG
        if let suite = ProcessInfo.processInfo.environment["EATSMART_SUITE"], let test = UserDefaults(suiteName: suite) { box = test }
        #endif
        self.saved = saved ?? box
        self.version = version ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    /// Counts one good moment. True when it is time to ask.
    func goodMoment(planDay: Int, now: Date = Date()) -> Bool {
        let moments = saved.integer(forKey: "rating.moments") + 1
        saved.set(moments, forKey: "rating.moments")
        guard moments >= Self.momentsNeeded, planDay >= Self.firstDay else { return false }
        guard saved.string(forKey: "rating.version") != version else { return false }
        if let last = saved.object(forKey: "rating.asked") as? Date, now.timeIntervalSince(last) < Self.daysBetween * 86_400 { return false }
        return true
    }

    func asked(now: Date = Date()) {
        saved.set(now, forKey: "rating.asked")
        saved.set(version, forKey: "rating.version")
    }
}
