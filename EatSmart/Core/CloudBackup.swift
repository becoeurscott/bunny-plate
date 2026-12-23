import Foundation
import SwiftUI

/// Where the one backup in iCloud lives.
protocol CloudShelf: AnyObject {
    /// False when this phone isn't signed in to iCloud, so nothing can leave it.
    var signedIn: Bool { get }
    func read() -> [String: Any]?
    func write(_ entry: [String: Any])
    func clear()
}

/// The person's own iCloud. It needs no account with us, and we can't see what is in it.
final class ICloudShelf: CloudShelf {
    private static let key = "backup.v1"
    private let cloud = NSUbiquitousKeyValueStore.default
    init() { cloud.synchronize() }
    var signedIn: Bool { FileManager.default.ubiquityIdentityToken != nil }
    func read() -> [String: Any]? { cloud.dictionary(forKey: Self.key) }
    func write(_ entry: [String: Any]) { cloud.set(entry, forKey: Self.key); cloud.synchronize() }
    func clear() { cloud.removeObject(forKey: Self.key); cloud.synchronize() }
}

/// Stands in for iCloud in tests.
final class DefaultsShelf: CloudShelf {
    var signedIn = true
    private let defaults: UserDefaults
    init(_ defaults: UserDefaults) { self.defaults = defaults }
    func read() -> [String: Any]? { defaults.dictionary(forKey: "backup.v1") }
    func write(_ entry: [String: Any]) { defaults.set(entry, forKey: "backup.v1") }
    func clear() { defaults.removeObject(forKey: "backup.v1") }
}

struct CloudCopy: Equatable {
    let data: Data
    let date: Date
    /// The phone that made it.
    let phone: String
}

enum CloudProblem: Equatable {
    case tooBig, otherPhone, signedOut

    var message: String {
        switch self {
        case .tooBig: "Your data is too big for iCloud backup, so the latest changes aren't in it. Save a backup file instead."
        case .signedOut: "iCloud looks turned off on this iPhone, so your backup isn't safe yet. Open the Settings app, sign in and turn on iCloud Drive."
        case .otherPhone: "Another iPhone now makes your iCloud backup, so this one stopped. Turn it on here to switch back."
        }
    }
}

/// An optional copy of everything in the person's own iCloud, renewed each time they leave the app.
/// Off until they turn it on. It never replaces a backup made by another phone without asking.
@MainActor
final class CloudBackup: ObservableObject {
    @Published private(set) var isOn: Bool { didSet { settings.set(isOn, forKey: "backup.on") } }
    @Published private(set) var copy: CloudCopy?
    @Published private(set) var problem: CloudProblem?

    /// iCloud allows 1 MB for everything an app keeps this way.
    static let limit = 900_000

    private let shelf: CloudShelf
    private let settings: UserDefaults
    private let phone: String
    private let now: () -> Date

    init(shelf: CloudShelf = ICloudShelf(), settings: UserDefaults = .standard, now: @escaping () -> Date = Date.init) {
        self.shelf = shelf
        self.settings = settings
        self.now = now
        phone = settings.string(forKey: "backup.phone") ?? UUID().uuidString
        settings.set(phone, forKey: "backup.phone")
        isOn = settings.bool(forKey: "backup.on")
        look()
    }

    /// Reads what is in iCloud now.
    func look() {
        copy = shelf.read().flatMap { entry in
            guard let packed = entry["data"] as? Data, let date = entry["date"] as? Date, let phone = entry["phone"] as? String,
                  let data = try? (packed as NSData).decompressed(using: .lzfse) as Data else { return nil }
            return CloudCopy(data: data, date: date, phone: phone)
        }
        if isOn, let copy, copy.phone != phone {
            isOn = false
            problem = .otherPhone
        }
        if isOn, !shelf.signedIn { problem = .signedOut } else if problem == .signedOut { problem = nil }
    }

    /// iCloud said something changed.
    func changed(_ note: Notification) {
        if note.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int == NSUbiquitousKeyValueStoreQuotaViolationChange { problem = .tooBig }
        look()
    }

    func backUp(_ store: AppStore) {
        look()
        guard isOn, store.onboarded, let data = store.backupData() else { return }
        put(data)
    }

    /// Starts backing up this phone, over whatever was in iCloud. Ask first when there is a copy.
    func turnOn(_ store: AppStore) {
        guard store.onboarded, let data = store.backupData() else { return }
        isOn = true
        put(data)
    }

    /// Stops, and leaves the last copy in iCloud.
    func turnOff() {
        isOn = false
        problem = nil
    }

    /// Brings the copy back to this phone, which makes the backup from now on.
    func restore(to store: AppStore) -> Bool {
        guard let copy, store.restoreBackup(copy.data) else { return false }
        turnOn(store)
        return true
    }

    func delete() {
        turnOff()
        shelf.clear()
        copy = nil
    }

    private func put(_ data: Data) {
        guard let packed = try? (data as NSData).compressed(using: .lzfse) as Data, packed.count < Self.limit else { return problem = .tooBig }
        shelf.write(["data": packed, "date": now(), "phone": phone])
        problem = nil
        look()
    }
}
