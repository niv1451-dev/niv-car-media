import NivCarMediaCore
import UIKit

/// Opens URLs in other apps through UIKit.
///
/// Uses "try to open and handle failure" instead of `canOpenURL`, which iOS 27
/// deprecates. So no `LSApplicationQueriesSchemes` entries are needed, and the
/// app never collects the list of installed apps (App Review 5.1.1(iv)).
@MainActor
final class UIApplicationURLOpener: URLOpening {
    func open(_ url: URL, universalLinksOnly: Bool) async -> Bool {
        let options: [UIApplication.OpenExternalURLOptionsKey: Any] =
            universalLinksOnly ? [.universalLinksOnly: true] : [:]
        return await UIApplication.shared.open(url, options: options)
    }
}
