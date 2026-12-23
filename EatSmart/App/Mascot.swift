import SwiftUI
import MaskoPlayer

/// Sprout, played by the Masko player from the released canvas.
/// The app key can only play this mascot's released canvases, so it is safe to ship.
@MainActor
final class SproutPlayer: ObservableObject {
    static let canvasURL = URL(string: "https://api.masko.ai/v1/canvases/b72e6b33-e136-40e5-a339-9463d8f6816e/delivery")!
    static let appKey = "masko_app_f2c93d134688a9aeef1b11d5e669976e071ff390b48d0b5456a74884dbbea2ac"

    let player: MaskoPlayer
    @Published var playing = false
    private var release: Task<Void, Never>?

    init() {
        player = MaskoPlayer(url: Self.canvasURL, appKey: Self.appKey)
        player.sound = false
        player.onEvent = { [weak self] event in
            if case .clip = event { self?.playing = true }
        }
    }

    /// Holds a reaction on for one play, then lets Sprout fall back to idle.
    func react(_ mood: MascotMood) {
        let input = mood == .celebrate ? "behavior::celebrate" : "behavior::error"
        let seconds = mood == .celebrate ? 3.0 : 2.3
        release?.cancel()
        player.set("behavior::celebrate", false)
        player.set("behavior::error", false)
        player.set(input, true, instant: true)
        release = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.player.set(input, false)
        }
    }
}

struct SproutView: View {
    @EnvironmentObject private var store: AppStore
    @StateObject private var sprout = SproutPlayer()
    var size: CGFloat = 200
    /// A reaction to play as soon as Sprout is on screen, for screens that open on a win.
    var greet: MascotMood?
    /// What a tap does. Without one, Sprout jumps.
    var onTap: (() -> Void)?

    var body: some View {
        ZStack {
            // Still picture until the first clip is on screen, and whenever the network is unavailable.
            if let drawing = store.buddy.shape.drawing {
                SproutDrawing(name: drawing)
            } else {
                if !sprout.playing { Image("Sprout").resizable().scaledToFit() }
                MaskoView(player: sprout.player)
                    .opacity(sprout.playing ? 1 : 0)
            }
        }
        .frame(width: size, height: size)
        .onChange(of: store.mascotTick) { sprout.react(store.mascotMood) }
        .onChange(of: sprout.playing) {
            if sprout.playing, let greet { sprout.react(greet) }
        }
        .onTapGesture { if let onTap { onTap() } else { sprout.react(.celebrate) } }
        .accessibilityLabel("Sprout, the Bunny Plate mascot")
        .accessibilityAddTraits(.isImage)
    }
}

extension BuddyShape {
    var drawing: String? {
        switch self {
        case .usual: nil
        case .round: "Sprout-round"
        case .skinny: "Sprout-skinny"
        }
    }
}

/// A Masko drawing, sized to match the animations around it.
struct SproutDrawing: View {
    static let scale = 0.84
    let name: String
    var body: some View { Image(name).resizable().scaledToFit().scaleEffect(Self.scale) }
}

/// Sprout at the barbell: he strains while you tap and heaves it overhead for each full bar.
@MainActor
final class SproutLifter: ObservableObject {
    private static let canvasURL = URL(string: "https://api.masko.ai/v1/canvases/7318b8bd-021c-44c3-9054-f21225257fa1/delivery")!
    private static let appKey = "masko_app_c1aacd19847dacb16a4c56e168d6174f9269716a1d7fac1b31d9559e6d326461"

    let player: MaskoPlayer
    @Published var playing = false
    /// How many times the bar has really gone overhead.
    @Published var lifts = 0

    init() {
        player = MaskoPlayer(url: Self.canvasURL, appKey: Self.appKey)
        player.sound = false
        player.onEvent = { [weak self] event in
            if case .clip(_, let kind, _) = event, kind != .still { self?.playing = true }
            if case .pose("lifthigh") = event { self?.lifts += 1 }
        }
        // The stills are drawn larger than the clips, so he would jump in size between moves.
        player.stills = false
        // Under a second each way, so he keeps pace with fast tapping.
        player.set("liftspeed", 2.8)
    }

    /// He strains harder as the bar fills.
    func strain(_ power: Double) { player.set("tempo", 0.7 + 1.6 * power) }
    func lift() { player.fire("action::liftrep", instant: true) }
}

struct SproutLifterView: View {
    @ObservedObject var lifter: SproutLifter
    var size: CGFloat

    var body: some View {
        ZStack {
            // Still pose until the clip is on screen, and whenever the network is unavailable.
            if !lifter.playing { Image("Sprout-lift").resizable().scaledToFit().scaleEffect(0.79) }
            MaskoView(player: lifter.player).opacity(lifter.playing ? 1 : 0)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sprout lifting a barbell")
    }
}

/// Sprout doing push-ups, running, or chatting from his couch.
@MainActor
final class SproutMoves: ObservableObject {
    enum Scene: String {
        case push, run, couch
        /// Drawing shown until the animation is on screen, and whenever the network is unavailable.
        var still: String { "Sprout-" + rawValue }
        var label: String {
            switch self {
            case .push: "Sprout doing push-ups"
            case .run: "Sprout running"
            case .couch: "Sprout on his couch"
            }
        }
        var action: String { self == .push ? "action::pushup" : "action::" + rawValue }
    }
    private static let canvasURL = URL(string: "https://api.masko.ai/v1/canvases/ede4acf5-2944-45fa-a31b-92d489116e0d/delivery")!
    private static let appKey = "masko_app_9da7fdc630c0b4cdeed95d262bc2470543e9f7261d2c7055921d87c41ef05359"

    let player: MaskoPlayer
    private var playing = false
    private var current = Scene.push
    /// The scene whose clip is really on screen. It follows `current` once the clip has loaded.
    @Published private var onScreen: Scene?
    private var wanted = Scene.push
    /// How many times he has really pushed himself all the way up.
    @Published var pushUps = 0

    init() {
        player = MaskoPlayer(url: Self.canvasURL, appKey: Self.appKey)
        player.sound = false
        player.stills = false
        player.set("pushspeed", 2.8)
        player.onEvent = { [weak self] event in self?.follow(event) }
    }

    func ready(_ scene: Scene) -> Bool { onScreen == scene }
    func show(_ scene: Scene) { wanted = scene; go() }
    /// From 0, easy, to 1, as fast as he can.
    func speed(_ effort: Double) { player.set("tempo", 0.7 + 1.6 * effort) }
    func pushUp() { player.fire("action::pushrep", instant: true) }

    private func go() {
        if playing && current != wanted { player.fire(wanted.action, instant: true) }
    }
    private func follow(_ event: MaskoPlayer.Event) {
        switch event {
        case .clip(let clip, let kind, _) where kind != .still:
            // Clips are named after their scene: push-up, run-loop, couch-loop.
            onScreen = Scene(rawValue: String(clip.prefix { $0 != "-" }))
            if !playing { playing = true; go() }
        case .pose(let pose):
            if pose == "pushhigh" { pushUps += 1 }
            current = Scene(rawValue: pose) ?? .push
        default: break
        }
    }
}

struct SproutMovesView: View {
    @ObservedObject var moves: SproutMoves
    let scene: SproutMoves.Scene
    var size: CGFloat

    var body: some View {
        ZStack {
            if !moves.ready(scene) { SproutDrawing(name: scene.still) }
            MaskoView(player: moves.player).opacity(moves.ready(scene) ? 1 : 0)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(scene.label)
    }
}

/// Sprout sitting at a bowl of carrots. He waits until you tap, eats the whole bowl, throws it aside and takes the next.
@MainActor
final class SproutEater: ObservableObject {
    private static let canvasURL = URL(string: "https://api.masko.ai/v1/canvases/bde3b81c-35a7-43e9-aa30-8692920ca8c9/delivery")!
    static let appKey = "masko_app_d1d6b9f293d79c882880f05e7f8f462f541eb5d4046c3caf38f9fce874a8d97d"

    let player: MaskoPlayer
    @Published private(set) var ready = false
    /// The first clip has played. From then on he holds its frames instead of the waiting picture.
    @Published private(set) var moving = false
    /// How many bowls he has emptied and replaced.
    @Published private(set) var bowls = 0

    init() {
        player = MaskoPlayer(url: Self.canvasURL, appKey: Self.appKey)
        player.sound = false
        // He takes his time.
        player.set("tempo", 0.75)
        player.onEvent = { [weak self] event in self?.follow(event) }
    }

    func eat() { player.fire("action::eat", instant: true) }

    private func follow(_ event: MaskoPlayer.Event) {
        switch event {
        case .clip(_, let kind, _):
            ready = true
            if kind != .still && !moving { moving = true; player.stills = false }
        case .pose("bowlfull"): if moving { bowls += 1 }
        default: break
        }
    }
}

struct SproutEaterView: View {
    @ObservedObject var eater: SproutEater
    var size: CGFloat

    var body: some View {
        ZStack {
            // Still picture until the bowl is on screen, and whenever the network is unavailable.
            if !eater.ready { Image("Sprout").resizable().scaledToFit() }
            // The waiting picture is drawn larger than the clips. Match them, so he doesn't change size.
            MaskoView(player: eater.player)
                .scaleEffect(eater.moving ? 1 : 0.8)
                .offset(y: eater.moving ? 0 : size * 0.047)
                .animation(nil, value: eater.moving)
                .opacity(eater.ready ? 1 : 0)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sprout sitting at a bowl of carrots")
    }
}

/// A single looping Sprout animation, played from its permanent Masko link, or from a released canvas for the trophy.
enum SproutClip: String {
    case cooking, shopping, training, trophy

    var url: URL {
        let base = "https://assets.masko.ai/ca7d9f89/sprout-j7y89z0l/"
        let file: String
        switch self {
        case .cooking: file = "cooking-16576088.mov"
        case .shopping: file = "shopping-b3b9f0e9.mov"
        case .training: file = "training-70d5ba35.mov"
        case .trophy: return URL(string: "https://api.masko.ai/v1/canvases/71af6163-457c-4ca1-9a37-7308f2861ab9/delivery")!
        }
        return URL(string: base + file)!
    }
    var still: String { "Sprout-" + rawValue }
    var label: String {
        switch self {
        case .cooking: "Sprout stirring a pan"
        case .shopping: "Sprout carrying a grocery bag"
        case .training: "Sprout lifting a dumbbell"
        case .trophy: "Sprout cheering with a gold trophy"
        }
    }
    /// The trophy picture is drawn larger than its animation.
    var stillScale: CGFloat { self == .trophy ? 0.8 : 1 }
}

@MainActor
final class SproutClipPlayer: ObservableObject {
    let player: MaskoPlayer
    @Published var playing = false

    init(_ clip: SproutClip) {
        player = clip == .trophy ? MaskoPlayer(url: clip.url, appKey: SproutEater.appKey) : MaskoPlayer(clip: clip.url)
        player.sound = false
        player.stills = false
        player.onEvent = { [weak self] event in
            if case .clip = event { self?.playing = true }
        }
    }
}

struct SproutClipView: View {
    let clip: SproutClip
    var size: CGFloat
    @StateObject private var holder: SproutClipPlayer

    init(_ clip: SproutClip, size: CGFloat = 150) {
        self.clip = clip
        self.size = size
        _holder = StateObject(wrappedValue: SproutClipPlayer(clip))
    }

    var body: some View {
        ZStack {
            // Still pose until the clip is on screen, and whenever the network is unavailable.
            if !holder.playing {
                Image(clip.still).resizable().scaledToFit().scaleEffect(clip.stillScale)
            }
            MaskoView(player: holder.player)
                .opacity(holder.playing ? 1 : 0)
        }
        .frame(width: size, height: size)
        .accessibilityLabel(clip.label)
        .accessibilityAddTraits(.isImage)
    }
}
