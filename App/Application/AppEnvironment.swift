import Foundation
import NivCarMediaCore

/// Composition root: the only place that chooses concrete implementations.
@MainActor
enum AppEnvironment {
    /// Set by UI tests (`-uiTesting`) for a clean, side-effect-free launch.
    static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("-uiTesting")
    }

    /// UI tests add `-uiTestingDriving` to simulate a detected drive.
    static var isUITestingDriving: Bool {
        ProcessInfo.processInfo.arguments.contains("-uiTestingDriving")
    }

    static func makeHomeViewModel() -> HomeViewModel {
        if isUITesting {
            return HomeViewModel(
                store: InMemoryPreferencesStore(),
                opener: UITestURLOpener(),
                browser: NoOpBrowserPresenter(),
                drivingMonitor: isUITestingDriving ? FixedDrivingMonitor(.driving) : NoDrivingMonitor()
            )
        }
        return HomeViewModel(
            store: UserDefaultsPreferencesStore(),
            opener: UIApplicationURLOpener(),
            browser: SafariBrowserPresenter(),
            feedback: HapticFeedback(),
            drivingMonitor: MotionDrivingMonitor()
        )
    }
}

/// Pretends every app opened, so UI tests never leave the app.
@MainActor
final class UITestURLOpener: URLOpening {
    func open(_ url: URL, universalLinksOnly: Bool) async -> Bool { true }
}

@MainActor
final class NoOpBrowserPresenter: BrowserPresenting {
    func presentInAppBrowser(_ url: URL) -> Bool { true }
}

enum AppInfo {
    static var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "0"
        let build = info?["CFBundleVersion"] as? String ?? "0"
        return "\(short) (\(build))"
    }
}
