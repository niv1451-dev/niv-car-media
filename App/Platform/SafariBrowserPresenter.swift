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
    /// Returns `false` only when nothing could be shown. When a browser is
    /// already on screen (a second tap during the opening animation), it does
    /// nothing and returns `true`: the user already sees the page.
    func presentInAppBrowser(_ url: URL) -> Bool {
        // SFSafariViewController raises an exception for non-http(s) URLs.
        guard url.isWebPage else { return false }
        guard let presenter = Self.topViewController() else { return false }
        if presenter is SFSafariViewController { return true }

        let configuration = SFSafariViewController.Configuration()
        configuration.entersReaderIfAvailable = false
        configuration.barCollapsingEnabled = true

        let safari = SFSafariViewController(url: url, configuration: configuration)
        // A neutral near-black that sits well with all four designs.
        safari.preferredBarTintColor = UIColor(red: 0.067, green: 0.078, blue: 0.098, alpha: 1)
        safari.preferredControlTintColor = .white
        safari.dismissButtonStyle = .close
        safari.modalPresentationStyle = .fullScreen

        if let dismissing = presenter.presentedViewController {
            // A sheet is still animating away. UIKit refuses to present over it,
            // so present once the dismissal has finished.
            guard let coordinator = dismissing.transitionCoordinator else { return false }
            coordinator.animate(alongsideTransition: nil) { _ in
                presenter.present(safari, animated: true)
            }
            return true
        }
        presenter.present(safari, animated: true)
        return true
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap(\.windows)
        let window = windows.first(where: \.isKeyWindow) ?? windows.first
        var top = window?.rootViewController
        // Skip a controller that is already going away (for example a sheet
        // being dismissed); presenting on it would silently fail.
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }
}
