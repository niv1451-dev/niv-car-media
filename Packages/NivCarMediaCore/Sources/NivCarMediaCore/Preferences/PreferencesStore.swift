import Foundation

/// Persistence for `UserPreferences`.
public protocol PreferencesStore: AnyObject {
    /// Returns `nil` when nothing is stored or the stored data is unreadable.
    func load() -> UserPreferences?
    func save(_ preferences: UserPreferences) throws
    func reset()
}

/// Stores preferences as JSON in `UserDefaults`. Small, synchronous and
/// available at launch, so the home screen renders from the first frame.
public final class UserDefaultsPreferencesStore: PreferencesStore {
    public static let defaultKey = "niv.car.media.preferences"
    /// Unreadable data is copied here before anything can overwrite it, so a
    /// future fix can still recover the user's settings.
    public static var backupSuffix: String { ".unreadable-backup" }

    private let defaults: UserDefaults
    private let key: String
    private let encoder: JSONEncoder
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults = .standard, key: String = UserDefaultsPreferencesStore.defaultKey) {
        self.defaults = defaults
        self.key = key
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder
    }

    public func load() -> UserPreferences? {
        guard let data = defaults.data(forKey: key) else { return nil }
        do {
            return try decoder.decode(UserPreferences.self, from: data)
        } catch {
            let backupKey = key + Self.backupSuffix
            if defaults.data(forKey: backupKey) == nil {
                defaults.set(data, forKey: backupKey)
            }
            return nil
        }
    }

    public func save(_ preferences: UserPreferences) throws {
        let data = try encoder.encode(preferences)
        defaults.set(data, forKey: key)
    }

    public func reset() {
        defaults.removeObject(forKey: key)
    }
}

/// For tests, SwiftUI previews and UI-test launches.
public final class InMemoryPreferencesStore: PreferencesStore {
    public private(set) var stored: UserPreferences?
    public private(set) var saveCount = 0
    public var failSaves = false

    public struct SaveError: Error {}

    public init(stored: UserPreferences? = nil) {
        self.stored = stored
    }

    public func load() -> UserPreferences? { stored }

    public func save(_ preferences: UserPreferences) throws {
        if failSaves { throw SaveError() }
        stored = preferences
        saveCount += 1
    }

    public func reset() { stored = nil }
}
