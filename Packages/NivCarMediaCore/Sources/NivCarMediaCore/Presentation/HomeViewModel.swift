import Foundation
import Observation

/// Presents a web page inside the app (SFSafariViewController on iOS).
@MainActor
public protocol BrowserPresenting {
    func presentInAppBrowser(_ url: URL)
}

/// Light tactile feedback on tap (UIImpactFeedbackGenerator on iOS).
@MainActor
public protocol FeedbackPlaying {
    func playTap()
}

public struct NoFeedback: FeedbackPlaying {
    public init() {}
    public func playTap() {}
}

/// A message shown to the user in an alert.
public struct UserNotice: Identifiable, Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case blockedWhileDriving(ServiceID)
        case openFailed(ServiceID)
        case saveFailed
    }

    public let id = UUID()
    public let kind: Kind
    public let title: String
    public let message: String

    static func blockedWhileDriving(_ service: MediaService) -> UserNotice {
        UserNotice(
            kind: .blockedWhileDriving(service.id),
            title: "לא זמין בזמן נסיעה",
            message: "\(service.displayName) זמין רק כשהרכב חונה."
        )
    }

    static func openFailed(_ service: MediaService) -> UserNotice {
        UserNotice(
            kind: .openFailed(service.id),
            title: "לא הצלחנו לפתוח את \(service.displayName)",
            message: "בדוק את החיבור לאינטרנט ונסה שוב."
        )
    }

    static let saveFailed = UserNotice(
        kind: .saveFailed,
        title: "ההגדרות לא נשמרו",
        message: "השינוי יחול עד לסגירת האפליקציה. נסה שוב מאוחר יותר."
    )
}

/// State and actions for the home, arrange and settings screens.
/// Platform-independent: iOS specifics are injected via the protocols above.
@MainActor
@Observable
public final class HomeViewModel {
    public private(set) var state: HomeState
    /// Set while asking the user to confirm the vehicle is parked.
    public var pendingParkedConfirmation: MediaService?
    public var notice: UserNotice?
    public private(set) var isLaunching = false
    public private(set) var drivingState: DrivingState = .unknown

    private let store: any PreferencesStore
    private let executor: LaunchExecutor
    private let planner = LaunchPlanner()
    private let browser: any BrowserPresenting
    private let feedback: any FeedbackPlaying

    public init(
        catalog: ServiceCatalog = .standard,
        store: any PreferencesStore,
        opener: any URLOpening,
        browser: any BrowserPresenting,
        feedback: any FeedbackPlaying = NoFeedback()
    ) {
        self.state = HomeState(catalog: catalog, preferences: store.load())
        self.store = store
        self.executor = LaunchExecutor(opener: opener)
        self.browser = browser
        self.feedback = feedback
    }

    // MARK: Read-only helpers for views

    public var visibleServices: [MediaService] { state.visibleServices }
    public var allServicesInOrder: [MediaService] { state.allServicesInOrder }
    public var preferences: UserPreferences { state.preferences }
    public func isFavorite(_ id: ServiceID) -> Bool { state.isFavorite(id) }
    public func isHidden(_ id: ServiceID) -> Bool { state.isHidden(id) }

    // MARK: Bindable settings (used with @Bindable in SwiftUI)

    public var filter: HomeFilter {
        get { state.preferences.filter }
        set { mutate { $0.setFilter(newValue) } }
    }

    public var openMode: OpenMode {
        get { state.preferences.openMode }
        set { mutate { $0.updateSettings { $0.openMode = newValue } } }
    }

    public var showClock: Bool {
        get { state.preferences.showClock }
        set { mutate { $0.updateSettings { $0.showClock = newValue } } }
    }

    public var showSafetyNotice: Bool {
        get { state.preferences.showSafetyNotice }
        set { mutate { $0.updateSettings { $0.showSafetyNotice = newValue } } }
    }

    public var hapticsEnabled: Bool {
        get { state.preferences.hapticsEnabled }
        set { mutate { $0.updateSettings { $0.hapticsEnabled = newValue } } }
    }

    public var isConfirmingParked: Bool {
        get { pendingParkedConfirmation != nil }
        set { if !newValue { pendingParkedConfirmation = nil } }
    }

    public var isShowingNotice: Bool {
        get { notice != nil }
        set { if !newValue { notice = nil } }
    }

    /// Receives a conservative motion classification from the platform layer.
    /// Unknown never means parked. If motion is detected while a confirmation
    /// dialog is open, the pending video launch is cancelled immediately.
    public func updateDrivingState(_ newState: DrivingState) {
        guard drivingState != newState else { return }
        drivingState = newState
        if newState == .driving, let pending = pendingParkedConfirmation {
            pendingParkedConfirmation = nil
            notice = .blockedWhileDriving(pending)
        }
    }

    // MARK: Launching

    /// Entry point for a tile tap.
    public func select(_ service: MediaService) async {
        if state.preferences.hapticsEnabled { feedback.playTap() }

        switch SafetyPolicy.decision(
            for: service,
            drivingState: drivingState
        ) {
        case .proceed:
            await open(service)
        case .confirmParked:
            pendingParkedConfirmation = service
        case .blockedWhileDriving:
            notice = .blockedWhileDriving(service)
        }
    }

    /// Called when the user confirms the vehicle is parked.
    public func confirmParked(_ service: MediaService) async {
        pendingParkedConfirmation = nil
        // Re-check: never open video while driving, even after a confirmation.
        guard drivingState != .driving else {
            notice = .blockedWhileDriving(service)
            return
        }
        await open(service)
    }

    public func cancelPendingLaunch() {
        pendingParkedConfirmation = nil
    }

    private func open(_ service: MediaService) async {
        // Ignore double taps while iOS is still switching apps.
        guard !isLaunching else { return }
        isLaunching = true
        defer { isLaunching = false }

        let steps = planner.plan(for: service, mode: state.preferences.openMode)
        switch await executor.execute(steps) {
        case .openedExternally:
            break
        case let .presentInAppBrowser(url):
            browser.presentInAppBrowser(url)
        case .failed:
            notice = .openFailed(service)
        }
    }

    // MARK: Editing

    public func toggleFavorite(_ id: ServiceID) {
        if state.preferences.hapticsEnabled { feedback.playTap() }
        mutate { $0.toggleFavorite(id) }
    }

    public func setHidden(_ id: ServiceID, _ hidden: Bool) {
        mutate { $0.setHidden(id, hidden) }
    }

    public func moveServices(fromOffsets source: IndexSet, toOffset destination: Int) {
        mutate { $0.moveServices(fromOffsets: source, toOffset: destination) }
    }

    public func moveService(_ id: ServiceID, by delta: Int) {
        mutate { $0.moveService(id, by: delta) }
    }

    public func resetLayout() {
        mutate { $0.resetLayout() }
    }

    /// Restores every setting to its default, including favorites.
    public func resetAllSettings() {
        store.reset()
        state = HomeState(catalog: state.catalog, preferences: nil)
        persist()
    }

    private func mutate(_ body: (inout HomeState) -> Void) {
        var copy = state
        body(&copy)
        guard copy != state else { return }
        state = copy
        persist()
    }

    private func persist() {
        do {
            try store.save(state.preferences)
        } catch {
            notice = .saveFailed
        }
    }
}
