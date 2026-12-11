import Foundation

/// The fixed list of services the app knows about.
public struct ServiceCatalog: Hashable, Sendable {
    public let services: [MediaService]

    public init(services: [MediaService]) {
        self.services = services
    }

    public var ids: [ServiceID] { services.map(\.id) }

    public func service(for id: ServiceID) -> MediaService? {
        services.first { $0.id == id }
    }
}

// MARK: - Validation

/// A problem in catalog data. `validate()` must return no issues for the shipped catalog.
public enum CatalogIssue: Hashable, Sendable {
    case duplicateID(ServiceID)
    case emptyDisplayName(ServiceID)
    case webURLNotHTTPS(ServiceID)
    case universalLinkNotHTTPS(ServiceID, URL)
    case customSchemeUsesWebScheme(ServiceID, URL)
    case invalidAppStoreID(ServiceID)
    case noFallback(ServiceID)
}

extension ServiceCatalog {
    public func validate() -> [CatalogIssue] {
        var issues: [CatalogIssue] = []
        var seen = Set<ServiceID>()

        for service in services {
            if !seen.insert(service.id).inserted {
                issues.append(.duplicateID(service.id))
            }
            if service.displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(.emptyDisplayName(service.id))
            }
            // SFSafariViewController only accepts http(s); we require https.
            if service.webURL.scheme?.lowercased() != "https" || service.webURL.host == nil {
                issues.append(.webURLNotHTTPS(service.id))
            }
            for link in service.appLinks {
                let scheme = link.url.scheme?.lowercased()
                switch link.kind {
                case .universalLink where scheme != "https":
                    issues.append(.universalLinkNotHTTPS(service.id, link.url))
                case .customScheme where scheme == "http" || scheme == "https" || scheme == nil:
                    issues.append(.customSchemeUsesWebScheme(service.id, link.url))
                default:
                    break
                }
            }
            if let appStoreID = service.appStoreID,
               appStoreID.isEmpty || !appStoreID.allSatisfy(\.isASCIIDigit) {
                issues.append(.invalidAppStoreID(service.id))
            }
            if !service.webFallbackUsable && service.appStoreURL == nil {
                issues.append(.noFallback(service.id))
            }
        }
        return issues
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}

// MARK: - Shipped catalog

extension ServiceCatalog {
    /// The six services requested for version 1.
    ///
    /// App Store IDs were verified against the iTunes lookup API (Israeli store, 2026-12-11).
    /// Link sources are documented in docs/CARPLAY.md, section "Opening the apps".
    public static let standard = ServiceCatalog(services: [
        MediaService(
            id: .youtube,
            displayName: "YouTube",
            subtitle: "סרטונים ומוזיקה",
            category: .video,
            drivingUsage: .parkedOnly,
            webURL: .constant("https://m.youtube.com/"),
            appLinks: [
                // youtube.com links open the app via Universal Links (YouTube Help 7174035).
                LaunchLink(url: .constant("https://www.youtube.com/"), kind: .universalLink, source: .officialDocumentation),
                LaunchLink(url: .constant("youtube://"), kind: .customScheme, source: .undocumented),
            ],
            appStoreID: "544007664",
            webFallbackUsable: true,
            brand: BrandStyle(
                background: .constant("#E62117"), foreground: .constant("#FFFFFF"), glow: .constant("#FF2828"),
                glyph: .symbol("play.fill"), logoAssetName: "logo.youtube"
            )
        ),
        MediaService(
            id: .waze,
            displayName: "Waze",
            subtitle: "ניווט ודיווחי דרך",
            category: .navigation,
            drivingUsage: .allowedWhileDriving,
            webURL: .constant("https://www.waze.com/live-map/"),
            appLinks: [
                // Documented deep-link base (developers.google.com/waze/deeplinks).
                LaunchLink(url: .constant("https://waze.com/ul"), kind: .universalLink, source: .officialDocumentation),
            ],
            appStoreID: "323229106",
            webFallbackUsable: true,
            brand: BrandStyle(
                background: .constant("#28A9E8"), foreground: .constant("#FFFFFF"), glow: .constant("#28A9E8"),
                glyph: .symbol("location.north.fill"), logoAssetName: "logo.waze"
            )
        ),
        MediaService(
            id: .googleMaps,
            displayName: "Google Maps",
            subtitle: "מפות וניווט",
            category: .navigation,
            drivingUsage: .allowedWhileDriving,
            webURL: .constant("https://maps.google.com/"),
            appLinks: [
                // Documented iOS URL scheme and Maps URLs (developers.google.com/maps/documentation/urls).
                LaunchLink(url: .constant("comgooglemaps://"), kind: .customScheme, source: .officialDocumentation),
                LaunchLink(url: .constant("https://www.google.com/maps/@?api=1&map_action=map"), kind: .universalLink, source: .officialDocumentation),
            ],
            appStoreID: "585027354",
            webFallbackUsable: true,
            brand: BrandStyle(
                background: .constant("#EAF2FF"), foreground: .constant("#3267BA"), glow: .constant("#4E95FF"),
                glyph: .symbol("mappin.and.ellipse"), logoAssetName: "logo.googlemaps"
            )
        ),
        MediaService(
            id: .tiktok,
            displayName: "TikTok",
            subtitle: "תוכן קצר וקליפים",
            category: .social,
            drivingUsage: .parkedOnly,
            webURL: .constant("https://www.tiktok.com/"),
            appLinks: [
                LaunchLink(url: .constant("https://www.tiktok.com/"), kind: .universalLink, source: .undocumented),
            ],
            appStoreID: "835599320",
            webFallbackUsable: true,
            brand: BrandStyle(
                background: .constant("#10151D"), foreground: .constant("#FFFFFF"), glow: .constant("#20D5D2"),
                glyph: .symbol("music.note"), logoAssetName: "logo.tiktok"
            )
        ),
        MediaService(
            id: .netflix,
            displayName: "Netflix",
            subtitle: "סדרות וסרטים",
            category: .video,
            drivingUsage: .parkedOnly,
            webURL: .constant("https://www.netflix.com/"),
            appLinks: [
                LaunchLink(url: .constant("https://www.netflix.com/"), kind: .universalLink, source: .undocumented),
                LaunchLink(url: .constant("nflx://"), kind: .customScheme, source: .undocumented),
            ],
            appStoreID: "363590051",
            // Netflix does not play video in mobile browsers; send users to the App Store instead.
            webFallbackUsable: false,
            brand: BrandStyle(
                background: .constant("#171717"), foreground: .constant("#E50914"), glow: .constant("#E50914"),
                glyph: .text("N"), logoAssetName: "logo.netflix"
            )
        ),
        MediaService(
            id: .channel13,
            displayName: "ערוץ 13",
            subtitle: "לוח שידורים ותוכן",
            category: .television,
            drivingUsage: .parkedOnly,
            webURL: .constant("https://13tv.co.il/tv-guide/"),
            appLinks: [
                // No public deep-link documentation; tried only if the "רשת 13+" app claims the domain.
                LaunchLink(url: .constant("https://13tv.co.il/tv-guide/"), kind: .universalLink, source: .undocumented),
            ],
            appStoreID: "322663128",
            webFallbackUsable: true,
            brand: BrandStyle(
                background: .constant("#D71920"), foreground: .constant("#FFFFFF"), glow: .constant("#ED2934"),
                glyph: .text("13"), logoAssetName: "logo.channel13"
            )
        ),
    ])
}

extension URL {
    /// Force-unwrapping initializer for compile-time constant URLs, verified by the catalog tests.
    static func constant(_ string: String) -> URL {
        guard let url = URL(string: string) else {
            preconditionFailure("Invalid URL constant: \(string)")
        }
        return url
    }
}
