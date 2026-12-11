import Foundation

/// Which tiles the home screen shows.
public enum HomeFilter: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case all
    case favorites

    public var id: String { rawValue }
}

/// Everything the user can customise. Persisted as JSON.
///
/// Decoding is deliberately lenient. Missing keys take defaults, unknown
/// service IDs are dropped, and unknown enum values fall back to defaults.
/// An app update can therefore never wipe a user's settings.
public struct UserPreferences: Hashable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    /// Display order of every service, including hidden ones.
    public var order: [ServiceID]
    public var favorites: [ServiceID]
    public var hidden: [ServiceID]
    public var filter: HomeFilter
    public var openMode: OpenMode
    public var showClock: Bool
    public var showSafetyNotice: Bool
    public var confirmBeforeParkedOnly: Bool
    public var hapticsEnabled: Bool

    public init(
        schemaVersion: Int = UserPreferences.currentSchemaVersion,
        order: [ServiceID] = [],
        favorites: [ServiceID] = [],
        hidden: [ServiceID] = [],
        filter: HomeFilter = .all,
        openMode: OpenMode = .preferApp,
        showClock: Bool = true,
        showSafetyNotice: Bool = true,
        confirmBeforeParkedOnly: Bool = true,
        hapticsEnabled: Bool = true
    ) {
        self.schemaVersion = schemaVersion
        self.order = order
        self.favorites = favorites
        self.hidden = hidden
        self.filter = filter
        self.openMode = openMode
        self.showClock = showClock
        self.showSafetyNotice = showSafetyNotice
        self.confirmBeforeParkedOnly = confirmBeforeParkedOnly
        self.hapticsEnabled = hapticsEnabled
    }

    public static func defaults(for catalog: ServiceCatalog) -> UserPreferences {
        UserPreferences(order: catalog.ids)
    }

    /// Makes the preferences consistent with the catalog:
    /// - drops duplicates and IDs the catalog no longer contains,
    /// - appends services added in a newer app version, in catalog order,
    /// - keeps favorites and hidden as subsets, in display order.
    public func reconciled(with catalog: ServiceCatalog) -> UserPreferences {
        let known = Set(catalog.ids)
        var copy = self
        copy.schemaVersion = Self.currentSchemaVersion
        copy.order = order.filter(known.contains).removingDuplicates()
        copy.order += catalog.ids.filter { !copy.order.contains($0) }

        let favoriteSet = Set(favorites)
        let hiddenSet = Set(hidden)
        copy.favorites = copy.order.filter(favoriteSet.contains)
        copy.hidden = copy.order.filter(hiddenSet.contains)
        return copy
    }
}

extension UserPreferences: Codable {
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, order, favorites, hidden, filter, openMode
        case showClock, showSafetyNotice, confirmBeforeParkedOnly, hapticsEnabled
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = UserPreferences()

        func ids(_ key: CodingKeys) -> [ServiceID] {
            let raw = (try? container.decodeIfPresent([String].self, forKey: key)) ?? nil
            return (raw ?? []).compactMap(ServiceID.init(rawValue:))
        }
        func value<T: Decodable>(_ type: T.Type, _ key: CodingKeys, _ fallback: T) -> T {
            ((try? container.decodeIfPresent(type, forKey: key)) ?? nil) ?? fallback
        }

        self.init(
            schemaVersion: value(Int.self, .schemaVersion, defaults.schemaVersion),
            order: ids(.order),
            favorites: ids(.favorites),
            hidden: ids(.hidden),
            filter: value(HomeFilter.self, .filter, defaults.filter),
            openMode: value(OpenMode.self, .openMode, defaults.openMode),
            showClock: value(Bool.self, .showClock, defaults.showClock),
            showSafetyNotice: value(Bool.self, .showSafetyNotice, defaults.showSafetyNotice),
            confirmBeforeParkedOnly: value(Bool.self, .confirmBeforeParkedOnly, defaults.confirmBeforeParkedOnly),
            hapticsEnabled: value(Bool.self, .hapticsEnabled, defaults.hapticsEnabled)
        )
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(order, forKey: .order)
        try container.encode(favorites, forKey: .favorites)
        try container.encode(hidden, forKey: .hidden)
        try container.encode(filter, forKey: .filter)
        try container.encode(openMode, forKey: .openMode)
        try container.encode(showClock, forKey: .showClock)
        try container.encode(showSafetyNotice, forKey: .showSafetyNotice)
        try container.encode(confirmBeforeParkedOnly, forKey: .confirmBeforeParkedOnly)
        try container.encode(hapticsEnabled, forKey: .hapticsEnabled)
    }
}
