import Foundation

/// What you can do together with Sprout.
enum BuddyMove: String, CaseIterable, Identifiable {
    case feed, lift, pushup, run
    var id: String { rawValue }
    var label: String {
        switch self {
        case .feed: "Feed"
        case .lift: "Lift"
        case .pushup: "Push-up"
        case .run: "Run"
        }
    }
    var emoji: String {
        switch self {
        case .feed: "🥕"
        case .lift: "🏋️"
        case .pushup: "💪"
        case .run: "🏃"
        }
    }
    var hint: String {
        switch self {
        case .feed: "Tap once and I'll eat the whole bowl"
        case .lift: "Tap fast to lift the weight!"
        case .pushup: "Tap fast to push me up!"
        case .run: "Tap faster, I run faster!"
        }
    }
    /// A whole bowl takes a while to eat, so three are plenty.
    var repsNeeded: Int { self == .feed ? 3 : 10 }
    /// Eating is one tap a bowl. The others need fast tapping for each single one.
    var needsSpeed: Bool { self != .feed }
    /// The bar stays full until the animation shows him all the way up.
    var goesUp: Bool { self == .lift || self == .pushup }
    /// What one full bar is called.
    var rep: String {
        switch self {
        case .feed: "bowl"
        case .lift: "lift"
        case .pushup: "push-up"
        case .run: "sprint"
        }
    }
    func count(_ n: Int) -> String { "\(n) of \(repsNeeded) \(rep)s" }
}

/// The power behind one lift. Fast taps build it up; it drains all the time, so slow taps never get there.
struct BuddyEffort: Equatable {
    private(set) var power = 0.0
    private(set) var reps = 0
    /// Seconds he still needs to push the bar up. Taps wait until it is overhead.
    private(set) var hold = 0.0
    /// How fast you are tapping, 0 to 1. Unlike the bar it carries on from one sprint to the next.
    private(set) var pace = 0.0
    static let perTap = 0.25
    static let drainPerSecond = 0.5
    static let liftSeconds = 0.8
    /// The longest wait for the animation, in case it never reports back.
    static let longestLift = 3.0
    /// One bowl without the animation, and the longest wait for it when it plays.
    static let bowlSeconds = 2.0
    static let longestBowl = 14.0

    let move: BuddyMove
    init(_ move: BuddyMove = .feed) { self.move = move }

    var done: Bool { reps >= move.repsNeeded }
    /// Busy with the bowl you gave him.
    var eating: Bool { move == .feed && hold > 0 }
    /// What to show as counted: a bowl counts once it is empty.
    var counted: Int { eating ? reps - 1 : reps }
    /// The last lift is over too, so he can say thank you.
    var finished: Bool { done && hold == 0 }
    var bar: Double { hold > 0 ? 1 : min(power, 1) }

    /// True when this tap finishes a lift.
    mutating func tap() -> Bool {
        guard !done else { return false }
        pace = min(1, pace + 0.23)
        guard hold == 0 else { return false }
        power += move.needsSpeed ? Self.perTap : 1
        guard power >= 1 else { return false }
        power = 0
        reps += 1
        if move.goesUp { hold = Self.liftSeconds }
        if move == .feed { hold = Self.bowlSeconds }
        return true
    }
    mutating func drain(_ seconds: Double) {
        pace -= pace * 1.2 * seconds
        if pace < 0.03 { pace = 0 }
        if hold > 0 { hold = max(0, hold - seconds); return }
        if power > 0 { power = max(0, power - Self.drainPerSecond * seconds) }
    }
    /// The animation is playing: wait for `overhead` rather than a fixed time.
    mutating func followLift() { if hold > 0 { hold = move == .feed ? Self.longestBowl : Self.longestLift } }
    /// The bar is up, or the next bowl is there. A short beat to enjoy it, then taps count again.
    mutating func overhead() { hold = min(hold, 0.25) }
    mutating func drop() { power = 0; hold = 0; pace = 0 }
}

/// How days without company show on his body. Each has its own drawing.
enum BuddyShape: Equatable { case usual, round, skinny }

/// Everything Sprout says and how he looks. He only ever talks about his own body, never the person's.
struct Buddy: Equatable {
    var name = ""
    var persona: Persona?
    var goal: Goal = .muscle
    /// Days he went without company, 0 to 6.
    var missed = 0
    /// His shape stays the same for people who should not be pushed about weight.
    var steadyShape = false
    var dayDone = false

    static let mostMissed = 6

    /// Rounder for people losing weight, skinnier for people building muscle, usual again once helped.
    var shape: BuddyShape {
        guard missed > 0, !steadyShape else { return .usual }
        switch goal {
        case .fatLoss, .recomp: return .round
        case .muscle, .performance: return .skinny
        }
    }

    var onCouch: Bool { persona == .solo }

    /// Chosen by the kind of person. After days away he asks for help with his shape instead, so the goal decides.
    var firstMove: BuddyMove {
        if persona == .solo { return .feed }
        if let persona, missed == 0 || steadyShape {
            switch persona {
            case .solo, .foodie: return .feed
            case .busy: return .run
            case .saver: return .pushup
            case .athlete: return .lift
            }
        }
        switch goal {
        case .muscle, .performance: return .lift
        case .fatLoss, .recomp: return .run
        }
    }

    private var hello: String { name.isEmpty ? "Hey!" : "Hey \(name)!" }

    var greeting: String {
        if missed > 0 {
            if persona == .solo { return "\(hello) The couch was too quiet without you. Help me get up?" }
            if steadyShape { return "\(hello) I missed you. Shall we start again, nice and easy?" }
            switch goal {
            case .fatLoss, .recomp: return "\(hello) I skipped my exercise and got a bit round. Help me move?"
            case .muscle, .performance: return "\(hello) I haven't lifted since you left and my muscles are shrinking. Help me?"
            }
        }
        if dayDone { return "\(hello) Today is all done. Want to play for a minute?" }
        switch persona {
        case .solo: return "\(hello) I saved you a spot. What are we eating today?"
        case .busy: return "\(hello) One quick round, then I'll let you go."
        case .saver: return "\(hello) Good food, small bill. Warm up with me?"
        case .athlete: return "\(hello) Time to train. Count my reps!"
        case .foodie: return "\(hello) Something smells good. Got a carrot for the chef?"
        case nil: return "\(hello) Ready for today? Warm up with me!"
        }
    }

    var thanks: String {
        let start = name.isEmpty ? "Thank you for helping me!" : "Thank you for helping me, \(name)!"
        return start + " " + push
    }

    /// Turns his effort into theirs.
    var push: String {
        if dayDone { return "You've done your part today too." }
        switch persona {
        case .solo: return "Now your turn: one easy meal, and I'll keep you company."
        case .busy: return "Now your turn. One quick meal counts."
        case .saver: return "Now your turn. Cooking at home is already a win."
        case .athlete: return "Now your turn. Fuel up and go get your goal."
        case .foodie: return "Now your turn. Go make something delicious."
        case nil: return "Now your turn. One meal at a time."
        }
    }

    func dayWon(_ day: Int) -> String {
        switch persona {
        case .solo: "You cooked and ate well, all by yourself. I'm proud of you!"
        case .busy: "Busy day, and you still did it!"
        case .saver: "You ate well and looked after your money!"
        case .athlete: goal == .muscle ? "Fuel in, muscles happy. That's how we grow!" : "Fuel in, training covered. Strong day!"
        case .foodie: "What a delicious day, chef!"
        case nil: "Every meal done. That's how goals happen!"
        }
    }
}
