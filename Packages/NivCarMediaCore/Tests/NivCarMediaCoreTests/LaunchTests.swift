import Foundation
import Testing
@testable import NivCarMediaCore

@Suite("Launch planner")
struct LaunchPlannerTests {
    let planner = LaunchPlanner()
    let catalog = ServiceCatalog.standard

    @Test("YouTube prefers the app, then the in-app browser")
    func youtubePreferApp() {
        let plan = planner.plan(for: catalog.required(.youtube), mode: .preferApp)
        #expect(plan == [
            .openApp(url("https://www.youtube.com/"), universalLinksOnly: true),
            .openApp(url("youtube://"), universalLinksOnly: false),
            .inAppBrowser(url("https://m.youtube.com/")),
        ])
    }

    @Test("Google Maps tries its documented scheme before the universal link")
    func googleMapsPreferApp() {
        let plan = planner.plan(for: catalog.required(.googleMaps), mode: .preferApp)
        #expect(plan.first == .openApp(url("comgooglemaps://"), universalLinksOnly: false))
        #expect(plan.last == .inAppBrowser(url("https://maps.google.com/")))
    }

    @Test("Netflix never falls back to a mobile website that cannot play")
    func netflixFallsBackToAppStore() {
        for mode in OpenMode.allCases {
            let plan = planner.plan(for: catalog.required(.netflix), mode: mode)
            #expect(plan.last == .appStore(url("https://apps.apple.com/app/id363590051")), "\(mode)")
            #expect(!plan.contains(.inAppBrowser(url("https://www.netflix.com/"))), "\(mode)")
            #expect(!plan.contains(.systemBrowser(url("https://www.netflix.com/"))), "\(mode)")
        }
    }

    @Test("In-app browser mode opens the owner's address directly")
    func inAppBrowserMode() {
        let plan = planner.plan(for: catalog.required(.channel13), mode: .inAppBrowser)
        #expect(plan == [.inAppBrowser(url("https://13tv.co.il/tv-guide/"))])
    }

    @Test("Safari mode hands the address to Safari")
    func systemBrowserMode() {
        let plan = planner.plan(for: catalog.required(.waze), mode: .systemBrowser)
        #expect(plan == [.systemBrowser(url("https://www.waze.com/live-map/"))])
    }

    @Test("Every service uses the expected final fallback in app-preferred mode")
    func appPreferredFallbacks() {
        for service in catalog.services {
            let plan = planner.plan(for: service, mode: .preferApp)
            if service.webFallbackUsable {
                #expect(plan.last == .inAppBrowser(service.webURL), "\(service.id)")
            } else if let appStoreURL = service.appStoreURL {
                #expect(plan.last == .appStore(appStoreURL), "\(service.id)")
            } else {
                Issue.record("\(service.id) has no usable final fallback")
            }
        }
    }

    @Test("Every configured app link is attempted before the final fallback")
    func appLinksPrecedeFallback() {
        for service in catalog.services {
            let plan = planner.plan(for: service, mode: .preferApp)
            let plannedLinks = plan.compactMap { step -> URL? in
                if case let .openApp(url, _) = step { return url }
                return nil
            }
            #expect(plannedLinks == service.appLinks.map(\.url), "\(service.id)")
        }
    }

    @Test("Every service has a non-empty plan in every mode, without duplicate steps")
    func plansAreWellFormed() {
        for service in catalog.services {
            for mode in OpenMode.allCases {
                let plan = planner.plan(for: service, mode: mode)
                #expect(!plan.isEmpty, "\(service.id) \(mode)")
                #expect(Set(plan).count == plan.count, "\(service.id) \(mode)")
            }
        }
    }

    @Test("Universal links are always opened with universalLinksOnly so they never bounce to Safari")
    func universalLinksAreStrict() {
        for service in catalog.services {
            for case let .openApp(link, universalLinksOnly) in planner.plan(for: service, mode: .preferApp) {
                let isWeb = link.scheme == "https"
                #expect(universalLinksOnly == isWeb, "\(service.id) \(link)")
            }
        }
    }
}

@Suite("Launch executor")
@MainActor
struct LaunchExecutorTests {
    @Test("Stops at the first step that succeeds")
    func stopsAtFirstSuccess() async {
        let opener = MockOpener(succeeding: ["youtube://"])
        let outcome = await LaunchExecutor(opener: opener).execute([
            .openApp(url("https://www.youtube.com/"), universalLinksOnly: true),
            .openApp(url("youtube://"), universalLinksOnly: false),
            .inAppBrowser(url("https://m.youtube.com/")),
        ])
        #expect(outcome == .openedExternally(url("youtube://")))
        #expect(opener.calls == [
            .init(url: url("https://www.youtube.com/"), universalLinksOnly: true),
            .init(url: url("youtube://"), universalLinksOnly: false),
        ])
    }

    @Test("Falls through to the in-app browser without calling the opener for it")
    func inAppBrowserEndsPlan() async {
        let opener = MockOpener()
        let outcome = await LaunchExecutor(opener: opener).execute([
            .openApp(url("https://waze.com/ul"), universalLinksOnly: true),
            .inAppBrowser(url("https://www.waze.com/live-map/")),
            .systemBrowser(url("https://never.example")),
        ])
        #expect(outcome == .presentInAppBrowser(url("https://www.waze.com/live-map/")))
        #expect(opener.calls.map(\.url) == [url("https://waze.com/ul")])
    }

    @Test("Reports failure with every attempted URL")
    func reportsFailure() async {
        let opener = MockOpener()
        let outcome = await LaunchExecutor(opener: opener).execute([
            .openApp(url("nflx://"), universalLinksOnly: false),
            .appStore(url("https://apps.apple.com/app/id363590051")),
        ])
        #expect(outcome == .failed(attempted: [url("nflx://"), url("https://apps.apple.com/app/id363590051")]))
        #expect(opener.calls.last?.universalLinksOnly == false)
    }

    @Test("An in-app browser step with a non-web address fails instead of crashing")
    func nonWebInAppBrowserStep() async {
        let opener = MockOpener()
        let outcome = await LaunchExecutor(opener: opener).execute([
            .inAppBrowser(url("youtube://watch")),
            .inAppBrowser(url("https:no-host")),
        ])
        #expect(outcome == .failed(attempted: [url("youtube://watch"), url("https:no-host")]))
        #expect(opener.calls.isEmpty)
    }

    @Test("Every shipped web address is a page the in-app browser can show")
    func catalogWebAddressesAreWebPages() {
        for service in ServiceCatalog.standard.services {
            #expect(service.webURL.isWebPage, "\(service.id)")
        }
    }

    @Test("An empty plan fails")
    func emptyPlan() async {
        #expect(await LaunchExecutor(opener: MockOpener()).execute([]) == .failed(attempted: []))
    }
}

@Suite("Safety policy")
struct SafetyPolicyTests {
    let catalog = ServiceCatalog.standard

    @Test("Navigation always proceeds", arguments: [DrivingState.unknown, .parked, .driving])
    func navigation(state: DrivingState) {
        for id in [ServiceID.waze, .googleMaps] {
            #expect(SafetyPolicy.decision(for: catalog.required(id), drivingState: state) == .proceed)
        }
    }

    @Test("Every parked-only service is blocked while driving and asks when motion is unknown")
    func video() {
        let videoServices = catalog.services.filter { $0.drivingUsage == .parkedOnly }
        #expect(videoServices.count == 4)
        for service in videoServices {
            #expect(SafetyPolicy.decision(for: service, drivingState: .driving) == .blockedWhileDriving, "\(service.id)")
            #expect(SafetyPolicy.decision(for: service, drivingState: .parked) == .proceed, "\(service.id)")
            #expect(SafetyPolicy.decision(for: service, drivingState: .unknown) == .confirmParked, "\(service.id)")
        }
    }
}
