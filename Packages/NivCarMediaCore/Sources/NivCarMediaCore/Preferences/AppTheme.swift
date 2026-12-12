/// The four home-screen designs the user can choose from.
///
/// Purely visual. Every theme shows the same six services in the same order
/// and sends every tap through the same `HomeViewModel.select(_:)`, so the
/// safety decisions are identical in all of them.
public enum AppTheme: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    /// Design 1, the official default: black and champagne.
    case noir
    /// Design 2: quiet German luxury, glass and ambient light.
    case grandTouring
    /// Design 3: sporty, charcoal and signal yellow.
    case corsa
    /// Design 4: clean, flat and minimal.
    case pure

    /// Used on first launch and whenever the stored value is missing or invalid.
    public static let `default`: AppTheme = .noir

    public var id: String { rawValue }
}
