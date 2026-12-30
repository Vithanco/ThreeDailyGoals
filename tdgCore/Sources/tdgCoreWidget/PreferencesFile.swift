import Foundation
import os

private let logger = Logger(subsystem: Bundle.safeSubsystem, category: "PreferencesFile")

/// A copy of the preferences for the MCP server: a command-line tool can't have the entitlement
/// to read them from iCloud.
public struct PreferencesFile: Sendable {
    private static let intKeys: [StorageKeys] = [
        .daysOfCompassCheck, .longestStreak, .expiryAfter, .compassCheckTimeHour, .compassCheckTimeMinute,
    ]
    private static let stringKeys: [StorageKeys] = [.lastCompassCheckString, .shortIdPrefix]

    private let url: URL

    public init(folder: URL) {
        url = folder.appending(path: "preferences.json")
    }

    /// Nil when the app hasn't written a copy yet.
    public func read() -> KeyValueStorage? {
        guard let data = try? Data(contentsOf: url),
            let values = try? JSONDecoder().decode([String: String].self, from: data)
        else { return nil }
        return TestPreferences(values: values)
    }

    func write(_ values: [String: String]) {
        do {
            try JSONEncoder().encode(values).write(to: url, options: .atomic)
        } catch {
            logger.error("Could not copy the preferences: \(error)")
        }
    }

    /// Leaves out values that were never set, so that `CloudPreferences` alone knows the defaults.
    static func sharedValues(of store: KeyValueStorage) -> [String: String] {
        let copy = TestPreferences()
        for key in intKeys { if let value = store.int(forKey: key) { copy.set(value, forKey: key) } }
        for key in stringKeys { copy.set(store.string(forKey: key), forKey: key) }
        if let value = store.bool(forKey: .notificationsEnabled) { copy.set(value, forKey: .notificationsEnabled) }
        return copy.values
    }
}

/// Writes every change to the `PreferencesFile` as well.
public final class MirroredKeyValueStore: KeyValueStorage {
    private let store: KeyValueStorage
    private let file: PreferencesFile
    private var written: [String: String]?

    public init(store: KeyValueStorage, file: PreferencesFile) {
        self.store = store
        self.file = file
        updateFile()
    }

    /// Only needed after changes from other devices, which don't go through this store.
    public func updateFile() {
        let values = PreferencesFile.sharedValues(of: store)
        guard values != written else { return }
        file.write(values)
        written = values
    }

    public func int(forKey key: StorageKeys) -> Int? {
        store.int(forKey: key)
    }

    public func set(_ value: Int, forKey key: StorageKeys) {
        store.set(value, forKey: key)
        updateFile()
    }

    public func string(forKey key: StorageKeys) -> String? {
        store.string(forKey: key)
    }

    public func set(_ aString: String?, forKey key: StorageKeys) {
        store.set(aString, forKey: key)
        updateFile()
    }

    public func bool(forKey key: StorageKeys) -> Bool? {
        store.bool(forKey: key)
    }

    public func set(_ value: Bool, forKey key: StorageKeys) {
        store.set(value, forKey: key)
        updateFile()
    }

    public func observeExternalChanges(_ handler: @escaping @MainActor @Sendable () -> Void) {
        store.observeExternalChanges(handler)
    }
}
