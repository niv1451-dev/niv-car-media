import Foundation
import NivCarMediaCore
import Observation
import SwiftUI

/// Composition root: the only place that chooses concrete implementations.
@MainActor
enum AppEnvironment {
    /// Set by UI tests (`-uiTesting`) for a clean, side-effect-free launch.
    static var isUITesting: Bool {
        arguments.contains("-uiTesting")
    }

    /// UI tests add `-uiTestingDriving` to simulate a detected drive.
    static var isUITestingDriving: Bool {
        arguments.contains("-uiTestingDriving")
    }

    /// `-uiTestingTheme <name>` starts a UI test in one of the four designs
    /// (noir, grandTouring, corsa, pure). Anything else keeps the default.
    static var uiTestingTheme: AppTheme? {
        guard let index = arguments.firstIndex(of: "-uiTestingTheme"), index + 1 < arguments.count else { return nil }
        return AppTheme(rawValue: arguments[index + 1])
    }

    /// `-uiTestingPersistent` keeps settings between launches, in a separate
    /// UserDefaults suite that never touches the user's own settings. Used to
    /// test that a chosen design survives closing the app.
    /// `-uiTestingResetStore` empties that suite first (a "fresh install").
    static var isUITestingPersistent: Bool {
        arguments.contains("-uiTestingPersistent")
    }

    static let uiTestingSuiteName = "NivCarMedia.UITests"

    /// `-uiTestingRealOpen` keeps the test settings and the simulated drive but
    /// opens services for real (the in-app browser on a simulator without the
    /// apps). Used by the screenshot tour to show a passenger opening YouTube.
    static var isUITestingRealOpen: Bool {
        arguments.contains("-uiTestingRealOpen")
    }

    private static var arguments: [String] { ProcessInfo.processInfo.arguments }

    static func makeHomeViewModel() -> HomeViewModel {
        if isUITesting {
            let opener: any URLOpening
            let browser: any BrowserPresenting
            if isUITestingRealOpen {
                opener = UIApplicationURLOpener()
                browser = SafariBrowserPresenter()
            } else {
                opener = UITestURLOpener()
                browser = NoOpBrowserPresenter()
            }
            return HomeViewModel(
                store: makeUITestingStore(),
                opener: opener,
                browser: browser,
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

    private static func makeUITestingStore() -> any PreferencesStore {
        if isUITestingPersistent, let defaults = UserDefaults(suiteName: uiTestingSuiteName) {
            let store = UserDefaultsPreferencesStore(defaults: defaults)
            if arguments.contains("-uiTestingResetStore") { store.reset() }
            return store
        }
        if let theme = uiTestingTheme {
            return InMemoryPreferencesStore(stored: UserPreferences(theme: theme))
        }
        return InMemoryPreferencesStore()
    }
}

/// Pretends every app opened, so UI tests never leave the app, and records
/// the address so a test can prove that a service was really opened.
@MainActor
final class UITestURLOpener: URLOpening {
    func open(_ url: URL, universalLinksOnly: Bool) async -> Bool {
        UITestLaunchLog.shared.lastOpened = url.absoluteString
        return true
    }
}

/// UI tests only: the last address the test opener was asked to open.
@MainActor
@Observable
final class UITestLaunchLog {
    static let shared = UITestLaunchLog()
    var lastOpened = "none"
}

/// UI tests only: the last opened address as an invisible text that the tests
/// read by its identifier. Drawn only with `-uiTesting`, never for users.
struct UITestLaunchProbe: View {
    var body: some View {
        Text(verbatim: UITestLaunchLog.shared.lastOpened)
            .font(.system(size: 1))
            .foregroundStyle(.clear)
            .frame(width: 1, height: 1)
            .allowsHitTesting(false)
            .accessibilityIdentifier("uitest.lastOpened")
    }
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
