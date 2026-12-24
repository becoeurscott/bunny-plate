import CryptoKit
import Foundation

/// What the server says about the app as a whole: maintenance, the oldest version still supported, and which
/// features are switched on. All of it is set in the admin dashboard, so it changes without an app update.
/// The app only asks: nothing about the person is sent, and the rules are applied here on the phone.
struct RemoteConfig: Codable, Equatable {
    struct Maintenance: Codable, Equatable {
        /// True while maintenance applies right now (the server works this out from the start and end times).
        var active = false
        /// "off", "read_only", "selected", "full" or "emergency".
        var mode = "off"
        var message = ""
        /// When people are told to expect the app back.
        var eta: Date?
        /// The features switched off while the mode is "selected".
        var features: [String] = []
        /// "all", "free" (only people without a subscription) or "premium" (only subscribers).
        var audience = "all"
        /// SHA-256 of the install ids that keep working: staff and testers.
        var bypass: [String] = []
    }

    struct Flag: Codable, Equatable {
        var enabled = true
        var minVersion: String?
        /// "all", "new" (the first week) or "returning".
        var users = "all"
        /// "all", "free" or "premium".
        var subscription = "all"
        var platforms = ["ios"]
        /// The share of people, out of 100, who get the feature.
        var rollout = 100
    }

    /// What the rules need to know about this phone. None of it leaves the phone.
    struct Person: Equatable {
        var premium: Bool
        var version: String
        var installID: String
        /// In the first week since the app was first opened.
        var isNew: Bool
    }

    /// A screen shown instead of the app.
    enum Block: Equatable {
        case maintenance(message: String, eta: Date?, urgent: Bool)
        case update(message: String, url: URL?)
    }

    var maintenance = Maintenance()
    var flags: [String: Flag] = [:]
    var minVersion: String?
    var forceUpdate = false
    var updateURL: String?
    var updateMessage: String?

    static let usualMessage = "We’re making improvements to your nutrition experience. We’ll be back shortly. Thank you for your patience!"

    /// The screen to show instead of the app, or nil when the app may be used.
    func block(for person: Person) -> Block? {
        if maintenance.active, ["full", "emergency"].contains(maintenance.mode), applies(maintenance.audience, to: person),
           !maintenance.bypass.contains(Self.hash(person.installID)) {
            return .maintenance(message: maintenance.message.isEmpty ? Self.usualMessage : maintenance.message, eta: maintenance.eta, urgent: maintenance.mode == "emergency")
        }
        if forceUpdate, let minVersion, Self.isOlder(person.version, than: minVersion) {
            return .update(message: updateMessage ?? "A new version of Bunny Plate is ready. Please update to keep going.", url: updateURL.flatMap(URL.init))
        }
        return nil
    }

    /// Whether a feature is switched on for this person. A feature the server doesn't mention is on.
    func isOn(_ key: String, for person: Person) -> Bool {
        if maintenance.active, maintenance.mode == "selected", maintenance.features.contains(key), applies(maintenance.audience, to: person),
           !maintenance.bypass.contains(Self.hash(person.installID)) { return false }
        guard let flag = flags[key] else { return true }
        guard flag.enabled, flag.platforms.contains("ios"), applies(flag.subscription, to: person) else { return false }
        if let oldest = flag.minVersion, Self.isOlder(person.version, than: oldest) { return false }
        if flag.users == "new", !person.isNew { return false }
        if flag.users == "returning", person.isNew { return false }
        return Self.place(of: person.installID, in: key) < flag.rollout
    }

    private func applies(_ audience: String, to person: Person) -> Bool {
        switch audience {
        case "free": !person.premium
        case "premium": person.premium
        default: true
        }
    }

    /// "1.9" is older than "1.10": the parts are compared as numbers.
    static func isOlder(_ version: String, than other: String) -> Bool {
        let a = version.split(separator: ".").map { Int($0) ?? 0 }, b = other.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0, y = i < b.count ? b[i] : 0
            if x != y { return x < y }
        }
        return false
    }

    /// Where this phone falls, from 0 to 99, for one feature. It never changes, so raising a feature's share
    /// only adds people, and each feature picks its own people.
    static func place(of installID: String, in key: String) -> Int {
        let digest = SHA256.hash(data: Data("\(installID):\(key)".utf8))
        return Int(digest.prefix(4).reduce(UInt32(0)) { $0 << 8 | UInt32($1) } % 100)
    }

    static func hash(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Reads the server's answer. Throws when it isn't one, so the copy on the phone stays.
    static func read(_ data: Data) throws -> RemoteConfig {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let m = root["maintenance"] as? [String: Any] else { throw URLError(.cannotParseResponse) }
        var config = RemoteConfig()
        config.maintenance = Maintenance(
            active: m["active"] as? Bool ?? false, mode: m["mode"] as? String ?? "off", message: m["message"] as? String ?? "",
            eta: (m["eta"] as? String).flatMap(date), features: m["features"] as? [String] ?? [],
            audience: m["audience"] as? String ?? "all", bypass: m["bypass"] as? [String] ?? [])
        for (key, value) in root["flags"] as? [String: [String: Any]] ?? [:] {
            config.flags[key] = Flag(
                enabled: value["enabled"] as? Bool ?? true, minVersion: value["min_version"] as? String, users: value["users"] as? String ?? "all",
                subscription: value["subscription"] as? String ?? "all", platforms: value["platforms"] as? [String] ?? ["ios"],
                rollout: value["rollout"] as? Int ?? 100)
        }
        let settings = root["settings"] as? [String: Any] ?? [:]
        config.minVersion = settings["app.min_version"] as? String
        config.forceUpdate = settings["app.force_update"] as? Bool ?? false
        config.updateURL = settings["app.update_url"] as? String
        config.updateMessage = settings["app.update_message"] as? String
        return config
    }

    /// The server writes times like 2026-12-24T10:00:00.123456+00:00.
    private static func date(_ text: String) -> Date? {
        let plain = text.replacingOccurrences(of: #"\.\d+"#, with: "", options: .regularExpression)
        return ISO8601DateFormatter().date(from: plain)
    }
}

/// Asks the server for the settings when the app opens and every few minutes after.
/// While the server can't be reached the last answer is used; with no answer yet, the app runs normally.
@MainActor
final class RemoteConfigServer: ObservableObject {
    static let address = URL(string: "https://bunnyplate.api.ebenezerdreamstudio.com/api/database/rpc/app_config")!
    /// Seconds between two questions to the server.
    static let pause = 300.0

    @Published private(set) var config: RemoteConfig
    /// A random id made the first time the app opens. It stays on the phone: it gives each feature's partial
    /// release a steady set of people, and lets staff keep working during maintenance.
    let installID: String
    private let firstOpened: Date
    private let session: URLSession
    private let file: URL
    private let version: String
    private var checked: Date?

    init(session: URLSession = URLSession(configuration: .ephemeral),
         file: URL = URL.applicationSupportDirectory.appendingPathComponent("Remote/config.json"),
         saved: UserDefaults? = nil, version: String? = nil) {
        var box = UserDefaults.standard
        #if DEBUG
        if let suite = ProcessInfo.processInfo.environment["EATSMART_SUITE"], let test = UserDefaults(suiteName: suite) { box = test }
        #endif
        let saved = saved ?? box
        self.session = session
        self.file = file
        self.version = version ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        if let id = saved.string(forKey: "install.id"), let first = saved.object(forKey: "install.first") as? Date {
            installID = id
            firstOpened = first
        } else {
            installID = UUID().uuidString.lowercased()
            firstOpened = Date()
            saved.set(installID, forKey: "install.id")
            saved.set(firstOpened, forKey: "install.first")
        }
        config = (try? JSONDecoder().decode(RemoteConfig.self, from: Data(contentsOf: file))) ?? RemoteConfig()
        #if DEBUG
        // To see the screens without touching the server: EATSMART_MAINTENANCE=full, emergency or update.
        switch ProcessInfo.processInfo.environment["EATSMART_MAINTENANCE"] {
        case "full": config.maintenance = .init(active: true, mode: "full", message: RemoteConfig.usualMessage, eta: Date().addingTimeInterval(3600))
        case "emergency": config.maintenance = .init(active: true, mode: "emergency", message: RemoteConfig.usualMessage)
        case "update": config.minVersion = "99.0"; config.forceUpdate = true
        default: break
        }
        #endif
    }

    func person(premium: Bool, now: Date = Date()) -> RemoteConfig.Person {
        RemoteConfig.Person(premium: premium, version: version, installID: installID, isNew: now.timeIntervalSince(firstOpened) < 7 * 86_400)
    }

    func block(premium: Bool) -> RemoteConfig.Block? { config.block(for: person(premium: premium)) }
    func isOn(_ key: String, premium: Bool) -> Bool { config.isOn(key, for: person(premium: premium)) }

    /// Asks at most once every few minutes. Keeps what it has when the server can't be reached.
    func refresh(now: Date = Date()) async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["EATSMART_MAINTENANCE"] != nil { return }
        #endif
        guard !RecipeServer.publicKey.isEmpty, checked.map({ now.timeIntervalSince($0) >= Self.pause }) ?? true else { return }
        let before = checked
        checked = now
        var request = URLRequest(url: Self.address, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer " + RecipeServer.publicKey, forHTTPHeaderField: "Authorization")
        request.httpBody = Data("{}".utf8)
        do {
            let (data, response) = try await session.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let new = try RemoteConfig.read(data)
            guard new != config else { return }
            config = new
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? JSONEncoder().encode(new).write(to: file, options: .atomic)
        } catch {
            checked = before // ask again next time
        }
    }
}
