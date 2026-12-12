import Foundation
import Testing
@testable import NivCarMediaCore

@Suite("Service catalog")
struct ServiceCatalogTests {
    let catalog = ServiceCatalog.standard

    @Test("Ships exactly the six requested services, in the requested order")
    func requestedServices() {
        #expect(catalog.ids == [.youtube, .waze, .googleMaps, .tiktok, .netflix, .channel13])
        #expect(catalog.services.map(\.displayName) == ["YouTube", "Waze", "Google Maps", "TikTok", "Netflix", "ערוץ 13"])
    }

    @Test("Web addresses are exactly the ones the product owner supplied")
    func webAddresses() {
        let expected: [ServiceID: String] = [
            .youtube: "https://m.youtube.com/",
            .waze: "https://www.waze.com/live-map/",
            .googleMaps: "https://maps.google.com/",
            .tiktok: "https://www.tiktok.com/",
            .netflix: "https://www.netflix.com/",
            .channel13: "https://13tv.co.il/tv-guide/",
        ]
        for service in catalog.services {
            #expect(service.webURL.absoluteString == expected[service.id], "\(service.id)")
        }
    }

    @Test("App Store IDs match the iTunes lookup verified on 2026-12-11")
    func appStoreIDs() {
        let expected: [ServiceID: String] = [
            .youtube: "544007664", .waze: "323229106", .googleMaps: "585027354",
            .tiktok: "835599320", .netflix: "363590051", .channel13: "322663128",
        ]
        for service in catalog.services {
            #expect(service.appStoreID == expected[service.id], "\(service.id)")
            #expect(service.appStoreURL?.absoluteString == "https://apps.apple.com/app/id\(expected[service.id]!)")
        }
    }

    @Test("Shipped catalog passes validation")
    func shippedCatalogIsValid() {
        #expect(catalog.validate().isEmpty)
    }

    @Test("Which app links are documented matches docs/CARPLAY.md section 7 (no invented links)")
    func linkDocumentationStatus() {
        let links = catalog.services.flatMap(\.appLinks)
        let undocumented = Set(links.filter { $0.source == .undocumented }.map(\.url.absoluteString))
        #expect(undocumented == [
            "youtube://",
            "https://www.tiktok.com/",
            "https://www.netflix.com/",
            "nflx://",
            "https://13tv.co.il/tv-guide/",
        ])
        let documented = Set(links.filter { $0.source == .officialDocumentation }.map(\.url.absoluteString))
        #expect(documented == [
            "https://www.youtube.com/",
            "https://waze.com/ul",
            "comgooglemaps://",
            "https://www.google.com/maps/@?api=1&map_action=map",
        ])
        // TikTok's snssdk1233 scheme is documented only for detection, never for opening.
        #expect(!links.contains { $0.url.scheme == "snssdk1233" })
    }

    @Test("Raw IDs match the web app's data-id values (shared persistence format)")
    func rawIDsMatchWebApp() {
        #expect(ServiceID.allCases.map(\.rawValue) == ["youtube", "waze", "maps", "tiktok", "netflix", "channel13"])
    }

    @Test("Only navigation services may be opened while driving")
    func drivingUsage() {
        for service in catalog.services {
            let expected: DrivingUsage = service.category == .navigation ? .allowedWhileDriving : .parkedOnly
            #expect(service.drivingUsage == expected, "\(service.id)")
        }
    }

    @Test("Netflix falls back to the App Store because its website cannot play on iPhone")
    func netflixFallback() {
        #expect(catalog.required(.netflix).webFallbackUsable == false)
        #expect(catalog.services.filter { !$0.webFallbackUsable }.map(\.id) == [.netflix])
    }

    @Test("Every brand color is a valid opaque color")
    func brandColors() {
        for service in catalog.services {
            for color in [service.brand.background, service.brand.foreground, service.brand.glow] {
                #expect(color.alpha == 1, "\(service.id)")
            }
            #expect(service.brand.logoAssetName.hasPrefix("logo."))
        }
    }

    @Test("Validation reports each kind of broken entry")
    func validationCatchesProblems() {
        let good = catalog.required(.waze)
        let broken = MediaService(
            id: .waze, displayName: "  ", subtitle: "", category: .navigation, drivingUsage: .allowedWhileDriving,
            webURL: url("http://example.com"),
            appLinks: [
                LaunchLink(url: url("waze://"), kind: .universalLink, source: .undocumented),
                LaunchLink(url: url("https://waze.com/ul"), kind: .customScheme, source: .undocumented),
            ],
            appStoreID: "12a", webFallbackUsable: true, brand: good.brand
        )
        let noFallback = MediaService(
            id: .netflix, displayName: "X", subtitle: "", category: .video, drivingUsage: .parkedOnly,
            webURL: url("https://example.com"), appLinks: [], appStoreID: nil, webFallbackUsable: false, brand: good.brand
        )
        let issues = ServiceCatalog(services: [good, broken, noFallback]).validate()

        #expect(issues.contains(.duplicateID(.waze)))
        #expect(issues.contains(.emptyDisplayName(.waze)))
        #expect(issues.contains(.webURLNotHTTPS(.waze)))
        #expect(issues.contains(.universalLinkNotHTTPS(.waze, url("waze://"))))
        #expect(issues.contains(.customSchemeUsesWebScheme(.waze, url("https://waze.com/ul"))))
        #expect(issues.contains(.invalidAppStoreID(.waze)))
        #expect(issues.contains(.noFallback(.netflix)))
    }
}

@Suite("RGBA color")
struct RGBAColorTests {
    @Test("Parses 3, 6 and 8 digit hex", arguments: [
        ("#FFF", "#FFFFFF"), ("e62117", "#E62117"), ("#080d18", "#080D18"), ("#11223380", "#11223380"),
    ])
    func parses(input: String, expected: String) throws {
        let color = try #require(RGBAColor(hex: input))
        #expect(color.hexString == expected)
    }

    @Test("Rejects malformed hex", arguments: ["", "#", "#12", "#12345", "#GGGGGG", "#1234567", "red"])
    func rejects(input: String) {
        #expect(RGBAColor(hex: input) == nil)
    }

    @Test("Clamps components into 0...1")
    func clamps() {
        let color = RGBAColor(red: 2, green: -1, blue: 0.5, alpha: 7)
        #expect(color.red == 1 && color.green == 0 && color.blue == 0.5 && color.alpha == 1)
    }
}
