import Foundation

/// A link that may open the service's native iOS app.
public struct LaunchLink: Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable {
        /// An https link the native app claims through Universal Links.
        /// Opened with `universalLinksOnly`, so it never falls back to Safari.
        case universalLink
        /// A custom URL scheme such as `comgooglemaps://`.
        case customScheme
    }

    /// How much we trust the link. Shown in docs and used to plan device tests.
    public enum Source: String, Hashable, Sendable {
        /// Published in the vendor's developer documentation.
        case officialDocumentation
        /// Widely used and observed to work, but not documented by the vendor.
        case undocumented
    }

    public let url: URL
    public let kind: Kind
    public let source: Source

    public init(url: URL, kind: Kind, source: Source) {
        self.url = url
        self.kind = kind
        self.source = source
    }
}

/// Visual identity of a tile. These are evocative placeholders, not official logos.
/// Official logos can be dropped into the asset catalog under `logoAssetName`
/// once their brand guidelines have been checked.
public struct BrandStyle: Hashable, Sendable {
    public enum Glyph: Hashable, Sendable {
        /// SF Symbol name.
        case symbol(String)
        /// Short text such as "N" or "13".
        case text(String)
    }

    public let background: RGBAColor
    public let foreground: RGBAColor
    public let glow: RGBAColor
    public let glyph: Glyph
    public let logoAssetName: String

    public init(background: RGBAColor, foreground: RGBAColor, glow: RGBAColor, glyph: Glyph, logoAssetName: String) {
        self.background = background
        self.foreground = foreground
        self.glow = glow
        self.glyph = glyph
        self.logoAssetName = logoAssetName
    }
}

/// One service on the home screen.
public struct MediaService: Identifiable, Hashable, Sendable {
    public let id: ServiceID
    public let displayName: String
    public let subtitle: String
    public let category: ServiceCategory
    public let drivingUsage: DrivingUsage
    /// The address given by the product owner. Used for the in-app browser.
    public let webURL: URL
    /// Tried in order when the user prefers the native app.
    public let appLinks: [LaunchLink]
    /// Numeric App Store identifier, verified with the iTunes lookup API.
    public let appStoreID: String?
    /// False when the website cannot really be used on an iPhone (e.g. Netflix
    /// does not play video in mobile browsers). Then the App Store is the fallback.
    public let webFallbackUsable: Bool
    public let brand: BrandStyle

    public init(
        id: ServiceID,
        displayName: String,
        subtitle: String,
        category: ServiceCategory,
        drivingUsage: DrivingUsage,
        webURL: URL,
        appLinks: [LaunchLink],
        appStoreID: String?,
        webFallbackUsable: Bool,
        brand: BrandStyle
    ) {
        self.id = id
        self.displayName = displayName
        self.subtitle = subtitle
        self.category = category
        self.drivingUsage = drivingUsage
        self.webURL = webURL
        self.appLinks = appLinks
        self.appStoreID = appStoreID
        self.webFallbackUsable = webFallbackUsable
        self.brand = brand
    }

    public var appStoreURL: URL? {
        guard let appStoreID else { return nil }
        return URL(string: "https://apps.apple.com/app/id\(appStoreID)")
    }
}
