import Foundation

/// How the user prefers services to open.
public enum OpenMode: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    /// Open the native app when installed, otherwise the in-app browser.
    case preferApp
    /// Always use the in-app browser (SFSafariViewController).
    case inAppBrowser
    /// Hand the web address to Safari.
    case systemBrowser

    public var id: String { rawValue }
}

/// One attempt in a launch plan.
public enum LaunchStep: Hashable, Sendable {
    /// Ask iOS to open the URL in another app. With `universalLinksOnly`
    /// iOS refuses instead of falling back to Safari.
    case openApp(URL, universalLinksOnly: Bool)
    /// Present the page inside NIV CAR MEDIA. Ends the plan when the address is a
    /// web page; any other address counts as a failed step.
    case inAppBrowser(URL)
    /// Open the page in Safari.
    case systemBrowser(URL)
    /// Open the service's App Store page.
    case appStore(URL)
}

/// Builds the ordered list of attempts for opening a service.
///
/// iOS 27 deprecates `canOpenURL` in favor of "try to open and handle the
/// failure", which is exactly what the plan + executor do. No URL schemes
/// need to be declared in `LSApplicationQueriesSchemes`.
public struct LaunchPlanner: Sendable {
    public init() {}

    public func plan(for service: MediaService, mode: OpenMode) -> [LaunchStep] {
        let steps: [LaunchStep]
        switch mode {
        case .preferApp:
            steps = appSteps(for: service) + [fallbackStep(for: service)]
        case .inAppBrowser:
            // A website that cannot work on iPhone (Netflix) would only show an error page,
            // so such services keep the app-first behaviour.
            steps = service.webFallbackUsable
                ? [.inAppBrowser(service.webURL)]
                : appSteps(for: service) + [fallbackStep(for: service)]
        case .systemBrowser:
            // Do not send services with unusable mobile web fallbacks to a dead-end page.
            // Try the native app first and use the App Store as the final fallback.
            steps = service.webFallbackUsable
                ? [.systemBrowser(service.webURL)]
                : appSteps(for: service) + [fallbackStep(for: service)]
        }
        return steps.removingDuplicates()
    }

    private func appSteps(for service: MediaService) -> [LaunchStep] {
        service.appLinks.map { link in
            .openApp(link.url, universalLinksOnly: link.kind == .universalLink)
        }
    }

    private func fallbackStep(for service: MediaService) -> LaunchStep {
        if !service.webFallbackUsable, let appStoreURL = service.appStoreURL {
            return .appStore(appStoreURL)
        }
        return .inAppBrowser(service.webURL)
    }
}

extension Array where Element: Hashable {
    func removingDuplicates() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
