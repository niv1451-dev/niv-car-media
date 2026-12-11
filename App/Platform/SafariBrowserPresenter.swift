import NivCarMediaCore
import SafariServices
import SwiftUI
import UIKit

/// Shows web pages in SFSafariViewController (WebKit, as App Review 2.5.6 requires).
///
/// It is presented through UIKit rather than a SwiftUI `fullScreenCover`.
/// Safari's own "Close" button then dismisses cleanly without leaving stale SwiftUI state.
@MainActor
final class SafariBrowserPresenter: BrowserPresenting {
    func presentInAppBrowser(_ url: URL) {
        // SFSafariViewController raises an exception for non-http(s) URLs.
        guard let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http" else { return }
        guard let presenter = Self.topViewController() else { return }

        let configuration = SFSafariViewController.Configuration()
        configuration.entersReaderIfAvailable = false
        configuration.barCollapsingEnabled = true

        let safari = SFSafariViewController(url: url, configuration: configuration)
        safari.preferredBarTintColor = UIColor(Theme.panel)
        safari.preferredControlTintColor = .white
        safari.dismissButtonStyle = .close
        safari.modalPresentationStyle = .fullScreen
        presenter.present(safari, animated: true)
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap(\.windows)
        let window = windows.first(where: \.isKeyWindow) ?? windows.first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
