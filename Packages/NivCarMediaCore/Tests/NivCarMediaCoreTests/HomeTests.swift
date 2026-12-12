import Foundation
import Testing
@testable import NivCarMediaCore

@Suite("Array move (SwiftUI onMove semantics)")
struct ArrayMoveTests {
    @Test("Matches SwiftUI's move(fromOffsets:toOffset:)", arguments: [
        ([0], 2, "bacd"),
        ([3], 0, "dabc"),
        ([1], 4, "acdb"),
        ([0, 2], 4, "bdac"),
        ([1, 2], 0, "bcad"),
        ([2], 2, "abcd"),
        ([2], 3, "abcd"),
        ([9], 0, "abcd"),   // out-of-range source is ignored
        ([0], 99, "bcda"),  // destination is clamped
    ])
    func move(source: [Int], destination: Int, expected: String) {
        let result = Array("abcd").moving(fromOffsets: IndexSet(source), toOffset: destination)
        #expect(String(result) == expected)
    }
}

@Suite("Home state")
struct HomeStateTests {
    let catalog = ServiceCatalog.standard

    @Test("Starts with every service visible in catalog order")
    func initial() {
        let state = HomeState(catalog: catalog, preferences: nil)
        #expect(state.visibleServices.map(\.id) == catalog.ids)
    }

    @Test("Favorites filter shows only favorites, in display order")
    func favoritesFilter() {
        var state = HomeState(catalog: catalog, preferences: nil)
        state.toggleFavorite(.netflix)
        state.toggleFavorite(.waze)
        state.setFilter(.favorites)
        #expect(state.visibleServices.map(\.id) == [.waze, .netflix])

        state.toggleFavorite(.waze)
        #expect(state.visibleServices.map(\.id) == [.netflix])
        #expect(!state.isFavorite(.waze))
    }

    @Test("Hidden services disappear from the home screen but stay in the arrange list")
    func hidden() {
        var state = HomeState(catalog: catalog, preferences: nil)
        state.setHidden(.tiktok, true)
        #expect(!state.visibleServices.map(\.id).contains(.tiktok))
        #expect(state.allServicesInOrder.map(\.id).contains(.tiktok))
        state.setHidden(.tiktok, false)
        #expect(state.visibleServices.count == 6)
    }

    @Test("Reordering changes the home screen order")
    func reorder() {
        var state = HomeState(catalog: catalog, preferences: nil)
        state.moveServices(fromOffsets: IndexSet(integer: 4), toOffset: 0) // Netflix first
        #expect(state.visibleServices.first?.id == .netflix)
        state.moveService(.netflix, by: 1)
        #expect(state.preferences.order.prefix(2) == [.youtube, .netflix])
        state.moveService(.youtube, by: -10) // clamped, no-op
        #expect(state.preferences.order.first == .youtube)
    }

    @Test("Reset layout restores order and visibility but keeps favorites")
    func resetLayout() {
        var state = HomeState(catalog: catalog, preferences: nil)
        state.toggleFavorite(.waze)
        state.setHidden(.youtube, true)
        state.moveServices(fromOffsets: IndexSet(integer: 5), toOffset: 0)
        state.resetLayout()
        #expect(state.preferences.order == catalog.ids)
        #expect(state.preferences.hidden.isEmpty)
        #expect(state.preferences.favorites == [.waze])
    }

    @Test("Moving services preserves hidden entries and clamps accessibility moves")
    func movingHiddenAndAccessibilityBounds() {
        var state = HomeState(catalog: catalog, preferences: nil)
        state.setHidden(.tiktok, true)
        // Catalog order: youtube 0, waze 1, maps 2, tiktok 3, netflix 4, channel13 5.
        // (0.1.8 used index 4, which is Netflix, so this test never passed.)
        state.moveServices(fromOffsets: IndexSet(integer: 3), toOffset: 0)
        #expect(state.preferences.order.first == .tiktok)
        #expect(state.isHidden(.tiktok))
        state.moveService(.tiktok, by: -100)
        #expect(state.preferences.order.first == .tiktok)
        state.moveService(.tiktok, by: 100)
        #expect(state.preferences.order.last == .tiktok)
        #expect(state.isHidden(.tiktok))
    }

    @Test("Reset layout keeps the selected filter as well as favorites")
    func resetLayoutKeepsFilter() {
        var state = HomeState(catalog: catalog, preferences: nil)
        state.toggleFavorite(.waze)
        state.toggleFavorite(.netflix)
        state.setFilter(.favorites)
        state.setHidden(.waze, true)
        state.resetLayout()
        #expect(state.preferences.filter == .favorites)
        #expect(state.visibleServices.map(\.id) == [.waze, .netflix])
    }

    @Test("Empty home screen explains why: no favorites, hidden favorites, or everything hidden")
    func emptyReasons() {
        var state = HomeState(catalog: catalog, preferences: nil)
        #expect(state.emptyReason == nil)

        state.setFilter(.favorites)
        #expect(state.emptyReason == .noFavorites)

        state.toggleFavorite(.waze)
        #expect(state.emptyReason == nil)
        state.setHidden(.waze, true)
        #expect(state.emptyReason == .favoritesHidden)

        state.setFilter(.all)
        #expect(state.emptyReason == nil)
        for id in catalog.ids { state.setHidden(id, true) }
        #expect(state.emptyReason == .allHidden)
    }

    @Test("Favorites and hidden lists follow the display order after a move")
    func listsFollowOrder() {
        var state = HomeState(catalog: catalog, preferences: nil)
        state.toggleFavorite(.youtube)
        state.toggleFavorite(.channel13)
        state.moveServices(fromOffsets: IndexSet(integer: 5), toOffset: 0)
        #expect(state.preferences.favorites == [.channel13, .youtube])
    }
}

@Suite("Home view model")
@MainActor
struct HomeViewModelTests {
    let catalog = ServiceCatalog.standard

    /// These tests describe the 0.1.x behaviour, which is exactly what the app
    /// does with the "are you the driver?" question turned off. The question
    /// (on by default since 0.2.0) has its own suite in PassengerModeTests.
    private func makeModel(
        store: InMemoryPreferencesStore = InMemoryPreferencesStore(stored: UserPreferences(asksIfDriver: false)),
        opener: any URLOpening = MockOpener(),
        browser: MockBrowser = MockBrowser(),
        feedback: MockFeedback = MockFeedback(),
        drivingMonitor: any DrivingStateMonitoring = NoDrivingMonitor()
    ) -> HomeViewModel {
        HomeViewModel(
            catalog: catalog, store: store, opener: opener, browser: browser,
            feedback: feedback, drivingMonitor: drivingMonitor
        )
    }

    @Test("Navigation opens immediately in the native app when installed")
    func navigationOpensApp() async {
        let opener = MockOpener(succeeding: ["https://waze.com/ul"])
        let browser = MockBrowser()
        let model = makeModel(opener: opener, browser: browser)
        await model.select(catalog.required(.waze))
        #expect(opener.calls.map(\.url) == [url("https://waze.com/ul")])
        #expect(browser.presented.isEmpty)
        #expect(model.pendingParkedConfirmation == nil)
    }

    @Test("Without the app installed, the owner's address opens in the in-app browser")
    func fallsBackToBrowser() async {
        let browser = MockBrowser()
        let model = makeModel(browser: browser)
        await model.select(catalog.required(.waze))
        #expect(browser.presented == [url("https://www.waze.com/live-map/")])
    }

    @Test("Video asks for a parked confirmation before opening")
    func videoNeedsConfirmation() async {
        let opener = MockOpener(succeeding: ["https://www.youtube.com/"])
        let model = makeModel(opener: opener)
        let youtube = catalog.required(.youtube)

        await model.select(youtube)
        #expect(model.pendingParkedConfirmation == youtube)
        #expect(model.isConfirmingParked)
        #expect(opener.calls.isEmpty)

        await model.confirmParked(youtube)
        #expect(model.pendingParkedConfirmation == nil)
        #expect(opener.calls.count == 1)
    }

    @Test("Cancelling the confirmation opens nothing")
    func cancelConfirmation() async {
        let opener = MockOpener()
        let model = makeModel(opener: opener)
        await model.select(catalog.required(.tiktok))
        model.isConfirmingParked = false
        #expect(model.pendingParkedConfirmation == nil)
        #expect(opener.calls.isEmpty)
    }

    @Test("Video is blocked while driving, even after a confirmation")
    func blockedWhileDriving() async {
        let opener = MockOpener()
        let model = makeModel(opener: opener)
        let netflix = catalog.required(.netflix)

        await model.select(netflix)          // unknown -> confirmation
        model.updateDrivingState(.driving) // car starts moving
        await model.confirmParked(netflix)
        #expect(model.notice?.kind == .blockedWhileDriving(.netflix))
        #expect(opener.calls.isEmpty)

        model.notice = nil
        await model.select(netflix)
        #expect(model.notice?.kind == .blockedWhileDriving(.netflix))
        #expect(opener.calls.isEmpty)
    }

    @Test("Detecting vehicle motion cancels a pending video confirmation")
    func motionCancelsPendingConfirmation() async {
        let opener = MockOpener()
        let model = makeModel(opener: opener)
        let youtube = catalog.required(.youtube)

        await model.select(youtube)
        #expect(model.pendingParkedConfirmation == youtube)
        model.updateDrivingState(.driving)

        #expect(model.pendingParkedConfirmation == nil)
        #expect(model.notice?.kind == .blockedWhileDriving(.youtube))
        await model.confirmParked(youtube)
        #expect(opener.calls.isEmpty)
    }

    @Test("The legacy confirmation preference cannot disable the parked confirmation")
    func confirmationCannotBeDisabled() async throws {
        let opener = MockOpener(succeeding: ["https://www.tiktok.com/"])
        let legacyPreferences = try JSONDecoder().decode(
            UserPreferences.self,
            from: Data("{\"confirmBeforeParkedOnly\":false}".utf8)
        )
        let model = makeModel(store: InMemoryPreferencesStore(stored: legacyPreferences), opener: opener)
        await model.select(catalog.required(.tiktok))
        #expect(model.pendingParkedConfirmation?.id == .tiktok)
        #expect(opener.calls.isEmpty)
    }

    @Test("When every launch attempt fails the user gets a clear message")
    func failureNotice() async {
        let model = makeModel()
        let netflix = catalog.required(.netflix)
        await model.select(netflix)
        #expect(model.pendingParkedConfirmation == netflix)
        await model.confirmParked(netflix)
        #expect(model.notice?.kind == .openFailed(.netflix))
        #expect(model.isShowingNotice)
        model.isShowingNotice = false
        #expect(model.notice == nil)
    }

    @Test("A second tap while launching is ignored")
    func doubleTapIgnored() async {
        let opener = GatedOpener()
        let model = makeModel(opener: opener)
        let waze = catalog.required(.waze)

        let first = Task { await model.select(waze) }
        await opener.waitUntilCalled()
        #expect(model.isLaunching)
        await model.select(waze)
        #expect(opener.callCount == 1)

        opener.release(result: true)
        await first.value
        #expect(!model.isLaunching)
    }

    @Test("Every change is persisted, and unchanged values are not re-saved")
    func persistence() {
        let store = InMemoryPreferencesStore()
        let model = makeModel(store: store)
        model.toggleFavorite(.waze)
        model.openMode = .inAppBrowser
        model.showClock = false
        #expect(store.saveCount == 3)
        #expect(store.stored?.favorites == [.waze])
        #expect(store.stored?.openMode == .inAppBrowser)
        #expect(store.stored?.showClock == false)

        model.showClock = false // no change
        #expect(store.saveCount == 3)
    }

    @Test("Saved preferences are restored on the next launch")
    func restoresOnLaunch() {
        let store = InMemoryPreferencesStore()
        let first = makeModel(store: store)
        first.toggleFavorite(.channel13)
        first.filter = .favorites
        first.moveServices(fromOffsets: IndexSet(integer: 5), toOffset: 0)

        let second = makeModel(store: store)
        #expect(second.filter == .favorites)
        #expect(second.visibleServices.map(\.id) == [.channel13])
        #expect(second.allServicesInOrder.first?.id == .channel13)
    }

    @Test("A failing save tells the user instead of failing silently")
    func saveFailure() {
        let store = InMemoryPreferencesStore()
        store.failSaves = true
        let model = makeModel(store: store)
        model.toggleFavorite(.waze)
        #expect(model.notice?.kind == .saveFailed)
        #expect(model.isFavorite(.waze)) // the change still applies for this session
    }

    @Test("Haptics follow the setting")
    func haptics() async {
        let feedback = MockFeedback()
        let model = makeModel(opener: MockOpener(succeeding: ["https://waze.com/ul"]), feedback: feedback)
        await model.select(catalog.required(.waze))
        #expect(feedback.taps == 1)
        model.hapticsEnabled = false
        await model.select(catalog.required(.waze))
        model.toggleFavorite(.waze)
        #expect(feedback.taps == 1)
    }

    @Test("Reset all settings restores defaults, including favorites")
    func resetAll() {
        let store = InMemoryPreferencesStore()
        let model = makeModel(store: store)
        model.toggleFavorite(.waze)
        model.setHidden(.youtube, true)
        model.openMode = .systemBrowser
        model.resetAllSettings()
        #expect(model.preferences == UserPreferences.defaults(for: catalog))
        #expect(store.stored == UserPreferences.defaults(for: catalog))
    }

    // MARK: Driving monitor wiring

    @Test("Monitoring follows the foreground state and is never started twice")
    func monitoringLifecycle() {
        let monitor = ManualDrivingMonitor()
        let model = makeModel(drivingMonitor: monitor)
        #expect(!monitor.isRunning)

        model.setDrivingMonitoringActive(true)
        model.setDrivingMonitoringActive(true)
        #expect(monitor.startCount == 1 && monitor.isRunning)

        monitor.report(.driving)
        #expect(model.drivingState == .driving)

        model.setDrivingMonitoringActive(false)
        model.setDrivingMonitoringActive(false)
        #expect(monitor.stopCount == 1 && !monitor.isRunning)

        model.setDrivingMonitoringActive(true)
        #expect(monitor.startCount == 2)
    }

    @Test("Driving reported by the monitor blocks video and lets navigation through")
    func monitorDrivingBlocksVideo() async {
        let opener = MockOpener(succeeding: ["https://waze.com/ul"])
        let model = makeModel(opener: opener, drivingMonitor: FixedDrivingMonitor(.driving))
        model.setDrivingMonitoringActive(true)

        await model.select(catalog.required(.youtube))
        #expect(model.notice?.kind == .blockedWhileDriving(.youtube))
        #expect(model.pendingParkedConfirmation == nil)

        model.notice = nil
        await model.select(catalog.required(.waze))
        #expect(model.notice == nil)
        #expect(opener.calls.map(\.url) == [url("https://waze.com/ul")])
    }

    @Test("Driving that starts while the parked dialog is open cancels it, through the monitor")
    func monitorCancelsOpenDialog() async {
        let monitor = ManualDrivingMonitor()
        let opener = MockOpener(succeeding: ["https://www.tiktok.com/"])
        let model = makeModel(opener: opener, drivingMonitor: monitor)
        model.setDrivingMonitoringActive(true)
        let tiktok = catalog.required(.tiktok)

        await model.select(tiktok)
        #expect(model.isConfirmingParked)
        monitor.report(.driving)
        #expect(!model.isConfirmingParked)
        #expect(model.notice?.kind == .blockedWhileDriving(.tiktok))

        // A late tap on the (already dismissed) confirm button still opens nothing.
        await model.confirmParked(tiktok)
        #expect(opener.calls.isEmpty)
    }

    @Test("Motion returning to unknown asks for confirmation again instead of assuming parked")
    func unknownAfterDrivingStillAsks() async {
        let monitor = ManualDrivingMonitor()
        let model = makeModel(drivingMonitor: monitor)
        model.setDrivingMonitoringActive(true)
        monitor.report(.driving)
        monitor.report(.unknown)
        await model.select(catalog.required(.netflix))
        #expect(model.pendingParkedConfirmation?.id == .netflix)
    }

    @Test("The blocked-while-driving message names the service and points to navigation")
    func blockedMessageIsClear() async throws {
        let model = makeModel(drivingMonitor: FixedDrivingMonitor(.driving))
        model.setDrivingMonitoringActive(true)
        await model.select(catalog.required(.channel13))
        let notice = try #require(model.notice)
        #expect(notice.message.contains("ערוץ 13"))
        #expect(notice.message.contains("Waze"))
    }

    // MARK: Launch failures and double opens

    @Test("If the in-app browser cannot be shown, the user gets a message instead of nothing")
    func browserFailureNotice() async {
        let browser = MockBrowser()
        browser.canPresent = false
        let model = makeModel(browser: browser)
        await model.select(catalog.required(.waze))
        #expect(model.notice?.kind == .openFailed(.waze))
        #expect(!model.isLaunching)
    }

    @Test("A malformed fallback address fails cleanly without reaching the browser")
    func malformedFallback() async throws {
        let broken = MediaService(
            id: .waze, displayName: "Waze", subtitle: "ניווט", category: .navigation,
            drivingUsage: .allowedWhileDriving,
            webURL: try #require(URL(string: "notaweb:page")),
            appLinks: [], appStoreID: nil, webFallbackUsable: true,
            brand: catalog.required(.waze).brand
        )
        let browser = MockBrowser()
        let model = HomeViewModel(
            catalog: ServiceCatalog(services: [broken]), store: InMemoryPreferencesStore(),
            opener: MockOpener(), browser: browser
        )
        await model.select(broken)
        #expect(browser.presented.isEmpty)
        #expect(model.notice?.kind == .openFailed(.waze))
    }

    @Test("Confirming twice while the first launch is still switching apps opens once")
    func doubleConfirmOpensOnce() async {
        let opener = GatedOpener()
        let model = makeModel(opener: opener)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)

        let first = Task { await model.confirmParked(youtube) }
        await opener.waitUntilCalled()
        await model.confirmParked(youtube)
        #expect(opener.callCount == 1)

        opener.release(result: true)
        await first.value
    }

    @Test("After an app opens, the home screen is left clean for when the user returns")
    func cleanStateAfterOpen() async {
        let opener = MockOpener(succeeding: ["https://www.youtube.com/"])
        let model = makeModel(opener: opener)
        let youtube = catalog.required(.youtube)
        await model.select(youtube)
        await model.confirmParked(youtube)
        #expect(opener.calls.count == 1)
        #expect(!model.isLaunching)
        #expect(model.pendingParkedConfirmation == nil)
        #expect(model.notice == nil)
    }

    // MARK: Empty state

    @Test("Show all leaves the favorites filter and is saved")
    func showAllFromEmptyState() {
        let store = InMemoryPreferencesStore()
        let model = makeModel(store: store)
        model.filter = .favorites
        #expect(model.emptyReason == .noFavorites)
        model.showAllServices()
        #expect(model.emptyReason == nil)
        #expect(store.stored?.filter == .all)
    }

    @Test("Hidden services, order, filter and every setting survive a relaunch")
    func fullRelaunch() {
        let store = InMemoryPreferencesStore()
        let first = makeModel(store: store)
        first.toggleFavorite(.waze)
        first.setHidden(.tiktok, true)
        first.moveService(.netflix, by: -4)
        first.filter = .favorites
        first.openMode = .systemBrowser
        first.showClock = false
        first.showSafetyNotice = false
        first.hapticsEnabled = false

        let second = makeModel(store: store)
        #expect(second.preferences == first.preferences)
        #expect(second.allServicesInOrder.first?.id == .netflix)
        #expect(second.isHidden(.tiktok))
        #expect(second.visibleServices.map(\.id) == [.waze])
    }
}
