import Foundation

/// Where the app keeps a person's data.
protocol AppStorageBox {
    /// Newest first: the current copy, then the one before it.
    func copies() -> [Data]
    func write(_ data: Data) throws
    /// Puts unreadable data aside instead of overwriting it.
    func setAside()
    func clear() throws
}

/// One private file on this iPhone. iOS encrypts it while the phone hasn't been unlocked since it started,
/// and it is part of the owner's own iPhone backup. CloudBackup can add a copy in their iCloud.
final class FileBox: AppStorageBox {
    static let legacyKey = "eatsmart.state.v1"

    private let folder: URL
    private let legacy: UserDefaults?
    private var keptPrevious = false
    private var current: URL { folder.appendingPathComponent("eatsmart.json") }
    private var previous: URL { folder.appendingPathComponent("eatsmart.previous.json") }

    init(folder: URL = URL.applicationSupportDirectory.appendingPathComponent("EatSmart", isDirectory: true), legacy: UserDefaults? = .standard) {
        self.folder = folder
        self.legacy = legacy
    }

    func copies() -> [Data] {
        [try? Data(contentsOf: current), try? Data(contentsOf: previous), legacy?.data(forKey: Self.legacyKey)].compactMap { $0 }
    }

    func write(_ data: Data) throws {
        let files = FileManager.default
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        // Once per launch, keep the last good copy next to the new one.
        if !keptPrevious, files.fileExists(atPath: current.path) {
            try Data(contentsOf: current).write(to: previous, options: Self.options)
        }
        keptPrevious = true
        try data.write(to: current, options: Self.options)
        // Older versions saved in the settings. Remove that only once the file is safely there.
        if legacy?.data(forKey: Self.legacyKey) != nil, (try? Data(contentsOf: current)) == data { legacy?.removeObject(forKey: Self.legacyKey) }
    }

    func setAside() {
        let place = folder.appendingPathComponent("eatsmart.unreadable.json")
        guard FileManager.default.fileExists(atPath: current.path) else { return }
        try? FileManager.default.removeItem(at: place)
        try? FileManager.default.moveItem(at: current, to: place)
    }

    func clear() throws {
        legacy?.removeObject(forKey: Self.legacyKey)
        if FileManager.default.fileExists(atPath: folder.path) { try FileManager.default.removeItem(at: folder) }
        keptPrevious = false
    }

    #if os(iOS)
    private static let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
    #else
    private static let options: Data.WritingOptions = [.atomic]
    #endif
}

/// Separate storage for tests.
final class DefaultsBox: AppStorageBox {
    private let defaults: UserDefaults
    init(_ defaults: UserDefaults) { self.defaults = defaults }
    func copies() -> [Data] { [defaults.data(forKey: FileBox.legacyKey)].compactMap { $0 } }
    func write(_ data: Data) { defaults.set(data, forKey: FileBox.legacyKey) }
    func setAside() {}
    func clear() { defaults.removeObject(forKey: FileBox.legacyKey) }
}

enum StorageProblem: Equatable {
    case restoredOlderCopy, unreadable, cannotSave

    var message: String {
        switch self {
        case .restoredOlderCopy: "Your latest data couldn't be read, so Bunny Plate opened the copy from just before. The last few changes may be missing."
        case .unreadable: "Your saved data couldn't be read. It has been put aside, not deleted. If you saved a backup, you can restore it now."
        case .cannotSave: "Bunny Plate can't save right now. Your iPhone may be out of space. Free some up before you close the app, or your latest changes will be lost."
        }
    }
}
