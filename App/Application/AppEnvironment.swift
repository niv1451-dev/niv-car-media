import Foundation
import NivCarMediaCore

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

    private static var arguments: [String] { ProcessInfo.processInfo.arguments }

    static func makeHomeViewModel() -> HomeViewModel {
        if isUITesting {
            return HomeViewModel(
                store: makeUITestingStore(),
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
