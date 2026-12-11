/// Stable identifier of a service shown on the home screen.
///
/// Raw values are persisted in user preferences and match the `data-id`
/// values used by the existing web app, so they must never be renamed.
public enum ServiceID: String, CaseIterable, Codable, Hashable, Sendable, Identifiable {
    case youtube
    case waze
    case googleMaps = "maps"
    case tiktok
    case netflix
    case channel13

    public var id: String { rawValue }
}

/// Broad content type of a service. Drives safety rules and grouping.
public enum ServiceCategory: String, Codable, Hashable, Sendable {
    case video
    case navigation
    case social
    case television
}

/// Whether a service may be opened while the vehicle is moving.
public enum DrivingUsage: String, Codable, Hashable, Sendable {
    /// Navigation apps. Their own CarPlay apps provide the in-car experience.
    case allowedWhileDriving
    /// Video and visual feeds. Only when the vehicle is parked.
    case parkedOnly
}
