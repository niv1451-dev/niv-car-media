import Foundation

/// Abstraction over `UIApplication.open(_:options:)` so launch logic is testable.
@MainActor
public protocol URLOpening {
    /// Returns `true` when iOS handed the URL to another app.
    func open(_ url: URL, universalLinksOnly: Bool) async -> Bool
}

/// What happened after running a launch plan.
public enum LaunchOutcome: Hashable, Sendable {
    /// Another app (native app, Safari or App Store) took over.
    case openedExternally(URL)
    /// The UI must present this page in the in-app browser.
    case presentInAppBrowser(URL)
    /// Every step failed.
    case failed(attempted: [URL])
}

/// Runs a launch plan step by step and stops at the first success.
@MainActor
public struct LaunchExecutor {
    private let opener: any URLOpening

    public init(opener: any URLOpening) {
        self.opener = opener
    }

    public func execute(_ steps: [LaunchStep]) async -> LaunchOutcome {
        var attempted: [URL] = []
        for step in steps {
            switch step {
            case let .openApp(url, universalLinksOnly):
                attempted.append(url)
                if await opener.open(url, universalLinksOnly: universalLinksOnly) {
                    return .openedExternally(url)
                }
            case let .systemBrowser(url), let .appStore(url):
                attempted.append(url)
                if await opener.open(url, universalLinksOnly: false) {
                    return .openedExternally(url)
                }
            case let .inAppBrowser(url):
                // The in-app browser can only show web pages. A malformed or
                // non-web address counts as a failed step instead of a crash.
                guard url.isWebPage else {
                    attempted.append(url)
                    continue
                }
                return .presentInAppBrowser(url)
            }
        }
        return .failed(attempted: attempted)
    }
}

extension URL {
    /// An http(s) address with a host: the only kind SFSafariViewController accepts.
    public var isWebPage: Bool {
        guard let scheme = scheme?.lowercased(), scheme == "https" || scheme == "http" else { return false }
        return !(host ?? "").isEmpty
    }
}
