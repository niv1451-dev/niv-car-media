import Foundation
import Observation

/// Presents a web page inside the app (SFSafariViewController on iOS).
@MainActor
public protocol BrowserPresenting {
    /// Returns `false` only when the page could not be shown (no window to
    /// present from, or the address is not a web page). When a browser is
    /// already on screen it does nothing and returns `true`.
    func presentInAppBrowser(_ url: URL) -> Bool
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
        /// A declared passenger tapped video while driving and passenger
        /// viewing is off. Not reachable while
        /// `SafetyPolicy.passengerVideoWhileDrivingEnabled` is on; kept so
        /// turning it off again stays a one-line change with a correct message.
        case passengerViewingUnavailable(ServiceID)
        case openFailed(ServiceID)
        case saveFailed
    }

    public let id = UUID()
    public let kind: Kind
    public let title: String
    public let message: String

    /// The service a driving block is about, or `nil` for other notices.
    /// The UI shows these as the driving-safety screen instead of an alert.
    public var blockedService: ServiceID? {
        switch kind {
        case let .blockedWhileDriving(id), let .passengerViewingUnavailable(id): id
        case .openFailed, .saveFailed: nil
        }
    }

    static func passengerViewingUnavailable(_ service: MediaService) -> UserNotice {
        UserNotice(
            kind: .passengerViewingUnavailable(service.id),
            title: "צפייה לנוסעים כבויה",
            message: "סימנת שאתה נוסע, אבל בגרסה הזו צפייה בזמן נסיעה כבויה גם לנוסעים. "
                + "\(service.displayName) ייפתח כשהרכב יחנה. "
                + "לניווט אפשר להשתמש ב-Waze או ב-Google Maps."
        )
    }

    static func blockedWhileDriving(_ service: MediaService) -> UserNotice {
        UserNotice(
            kind: .blockedWhileDriving(service.id),
            title: "וידאו חסום בזמן נסיעה",
            message: "זוהתה נסיעה, ולכן \(service.displayName) לא ייפתח. "
                + "שירותי וידאו זמינים רק כשהרכב חונה. "
                + "לניווט אפשר להשתמש ב-Waze או ב-Google Maps. "
                + "אם כבר עצרת וחנית, נסה שוב בעוד כדקה."
        )
    }

    static func openFailed(_ service: MediaService) -> UserNotice {
        UserNotice(
            kind: .openFailed(service.id),
            title: "לא הצלחנו לפתוח את \(service.displayName)",
            message: "ייתכן שהאפליקציה לא מותקנת, שאין חיבור לאינטרנט, או שהפתיחה חסומה בהגדרות המכשיר (למשל זמן מסך). "
                + "נסה שוב, או בחר אופן פתיחה אחר במסך ההגדרות."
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
    /// Set while asking "are you the driver?" (video tapped while driving).
    public var pendingDriverQuestion: MediaService?
    /// Set while someone who answered "no" confirms they are a passenger.
    public var pendingPassengerConfirmation: MediaService?
    public var notice: UserNotice?
    public private(set) var isLaunching = false
    public private(set) var drivingState: DrivingState = .unknown
    /// What the user said during the current drive. Memory only: never saved,
    /// cleared when the drive ends, when the question is turned off, and on
    /// every launch. Not proof of who holds the phone.
    public private(set) var occupant: OccupantDeclaration = .unanswered

    private let store: any PreferencesStore
    private let executor: LaunchExecutor
    private let planner = LaunchPlanner()
    private let browser: any BrowserPresenting
    private let feedback: any FeedbackPlaying
    private let drivingMonitor: any DrivingStateMonitoring
    private var isMonitoringDriving = false

    public init(
        catalog: ServiceCatalog = .standard,
        store: any PreferencesStore,
        opener: any URLOpening,
        browser: any BrowserPresenting,
        feedback: any FeedbackPlaying = NoFeedback(),
        drivingMonitor: any DrivingStateMonitoring = NoDrivingMonitor()
    ) {
        self.state = HomeState(catalog: catalog, preferences: store.load())
        self.store = store
        self.executor = LaunchExecutor(opener: opener)
        self.browser = browser
        self.feedback = feedback
        self.drivingMonitor = drivingMonitor
    }

    // MARK: Read-only helpers for views

    public var visibleServices: [MediaService] { state.visibleServices }
    public var allServicesInOrder: [MediaService] { state.allServicesInOrder }
    public var preferences: UserPreferences { state.preferences }
    public func isFavorite(_ id: ServiceID) -> Bool { state.isFavorite(id) }
    public func isHidden(_ id: ServiceID) -> Bool { state.isHidden(id) }
    /// Why the home screen has no tiles, or `nil` when it has some.
    public var emptyReason: HomeState.EmptyReason? { state.emptyReason }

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

    /// The home-screen design. Changing it never changes what may open.
    public var theme: AppTheme {
        get { state.preferences.theme }
        set { mutate { $0.updateSettings { $0.theme = newValue } } }
    }

    /// Whether video tapped while driving first asks "are you the driver?".
    /// Turning it off ends passenger mode at once: everyone is the driver.
    public var asksIfDriver: Bool {
        get { state.preferences.asksIfDriver }
        set {
            mutate { $0.updateSettings { $0.asksIfDriver = newValue } }
            if !newValue { clearOccupant() }
        }
    }

    /// True while the user has declared themselves a passenger during this drive.
    public var isPassengerMode: Bool {
        drivingState == .driving && occupant == .passenger
    }

    public var isConfirmingParked: Bool {
        get { pendingParkedConfirmation != nil }
        set { if !newValue { pendingParkedConfirmation = nil } }
    }

    public var isAskingIfDriver: Bool {
        get { pendingDriverQuestion != nil }
        set { if !newValue { pendingDriverQuestion = nil } }
    }

    public var isConfirmingPassenger: Bool {
        get { pendingPassengerConfirmation != nil }
        set { if !newValue { pendingPassengerConfirmation = nil } }
    }

    public var isShowingNotice: Bool {
        get { notice != nil }
        set { if !newValue { notice = nil } }
    }

    /// Starts motion monitoring while the app is in the foreground and stops it
    /// otherwise. Called by the UI on every scene-phase change; repeated calls
    /// with the same value do nothing.
    public func setDrivingMonitoringActive(_ active: Bool) {
        guard active != isMonitoringDriving else { return }
        isMonitoringDriving = active
        if active {
            drivingMonitor.start { [weak self] newState in
                self?.updateDrivingState(newState)
            }
        } else {
            drivingMonitor.stop()
        }
    }

    /// Receives a conservative motion classification from the platform layer.
    /// Unknown never means parked. If motion is detected while a confirmation
    /// dialog is open, the pending video launch is cancelled immediately.
    /// When the drive ends, the driver/passenger answer is forgotten, so the
    /// next drive asks again.
    public func updateDrivingState(_ newState: DrivingState) {
        guard drivingState != newState else { return }
        drivingState = newState
        if newState != .driving {
            clearOccupant()
        }
        if newState == .driving, let pending = pendingParkedConfirmation {
            pendingParkedConfirmation = nil
            notice = .blockedWhileDriving(pending)
        }
    }

    // MARK: Launching

    /// Entry point for a tile tap.
    public func select(_ service: MediaService) async {
        if state.preferences.hapticsEnabled { feedback.playTap() }
        await decide(service)
    }

    /// Applies the one shared safety decision. Every path that could open a
    /// service goes through here or through `confirmParked`.
    private func decide(_ service: MediaService) async {
        switch SafetyPolicy.decision(
            for: service,
            drivingState: drivingState,
            occupant: occupant,
            asksIfDriver: state.preferences.asksIfDriver
        ) {
        case .proceed:
            await open(service)
        case .confirmParked:
            pendingParkedConfirmation = service
        case .askIfDriver:
            pendingDriverQuestion = service
        case .blockedWhileDriving:
            notice = occupant == .passenger
                ? .passengerViewingUnavailable(service)
                : .blockedWhileDriving(service)
        }
    }

    /// The answer to "are you the driver?". "Yes" blocks video for the rest of
    /// this drive without asking again; "no" asks for an explicit confirmation.
    public func answerDriverQuestion(_ service: MediaService, isDriver: Bool) async {
        pendingDriverQuestion = nil
        // The drive ended while the question was open: decide again from scratch.
        guard drivingState == .driving, state.preferences.asksIfDriver else {
            await decide(service)
            return
        }
        if isDriver {
            occupant = .driver
            await decide(service)
        } else {
            pendingPassengerConfirmation = service
        }
    }

    /// "I am not driving and the screen is not visible to the driver."
    /// Records passenger mode for this drive only and opens the tapped
    /// service; later taps during the drive open without asking again.
    /// The same decision as every other tap: SafetyPolicy, through `decide`.
    public func confirmPassenger(_ service: MediaService) async {
        pendingPassengerConfirmation = nil
        guard drivingState == .driving, state.preferences.asksIfDriver else {
            await decide(service)
            return
        }
        occupant = .passenger
        await decide(service)
    }

    public func cancelDriverQuestion() {
        pendingDriverQuestion = nil
        pendingPassengerConfirmation = nil
    }

    /// "I am the driver": ends passenger mode immediately, so video is locked
    /// again until the drive ends. It is not asked again during this drive.
    public func declareDriver() {
        guard drivingState == .driving else { return }
        occupant = .driver
    }

    private func clearOccupant() {
        occupant = .unanswered
        pendingDriverQuestion = nil
        pendingPassengerConfirmation = nil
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
            if !browser.presentInAppBrowser(url) {
                notice = .openFailed(service)
            }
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

    /// Switches the home screen back to every visible service (used by the empty state).
    public func showAllServices() {
        filter = .all
    }

    /// Restores every setting to its default, including favorites.
    public func resetAllSettings() {
        store.reset()
        state = HomeState(catalog: state.catalog, preferences: nil)
        clearOccupant()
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
