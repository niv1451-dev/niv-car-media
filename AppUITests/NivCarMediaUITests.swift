import XCTest

/// Smoke tests for the main flows. Run on a simulator (requires a Mac or CI).
/// The app is launched with `-uiTesting`: in-memory settings, no real app switching
/// and no motion sensor. `-uiTestingDriving` simulates a detected drive.
final class NivCarMediaUITests: XCTestCase {
    private let serviceIDs = ["youtube", "waze", "maps", "tiktok", "netflix", "channel13"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchApp(driving: Bool = false, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + (driving ? ["-uiTestingDriving"] : []) + extra
        app.launch()
        return app
    }

    /// A SwiftUI Toggle row reports the whole row as the switch. From iOS 17 the
    /// row's centre is the label, which does not toggle, so tap the inner switch.
    @MainActor
    private func toggle(_ element: XCUIElement) {
        let inner = element.switches.firstMatch
        (inner.exists ? inner : element).tap()
    }

    /// Waits until a switch shows `value`. A busy CI simulator can redraw a
    /// switch late: in run 31 one still read "1" 0.4 s after the tap and
    /// showed "0" on the retry.
    @MainActor
    private func assertSwitch(_ element: XCUIElement, shows value: String, timeout: TimeInterval = 5,
                              file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: element)
        let result = XCTWaiter().wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "\(element.identifier) shows \(String(describing: element.value)), expected \(value)",
                       file: file, line: line)
    }

    /// Scrolls a settings form until the element exists and can be tapped.
    @MainActor
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        let form = app.collectionViews.firstMatch
        var attempts = 0
        while !(element.exists && element.isHittable) && attempts < 6 {
            (form.exists ? form : app).swipeUp()
            attempts += 1
        }
    }

    /// Favorites are marked in the arrange screen (or by a long press on a service).
    @MainActor
    private func markFavorite(_ id: String, in app: XCUIApplication) {
        app.buttons["home.arrange"].tap()
        let star = app.buttons["arrange.favorite.\(id)"]
        XCTAssertTrue(star.waitForExistence(timeout: 3))
        star.tap()
        app.buttons["arrange.done"].tap()
    }

    // MARK: Home

    @MainActor
    func testHomeShowsAllSixServices() {
        let app = launchApp()
        for id in serviceIDs {
            XCTAssertTrue(app.buttons["tile.\(id)"].waitForExistence(timeout: 5), "Missing tile \(id)")
        }
    }

    @MainActor
    func testHomeControlsRemainAvailableAcrossSupportedLayouts() {
        let app = launchApp()
        XCTAssertTrue(app.buttons["home.arrange"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["home.settings"].exists)
        XCTAssertTrue(app.buttons["home.filter.all"].exists)
        XCTAssertTrue(app.buttons["home.filter.favorites"].exists)
        for id in serviceIDs {
            XCTAssertTrue(app.buttons["tile.\(id)"].exists, "Missing tile \(id) in supported layout")
        }
    }

    @MainActor
    func testFavoritesFilterShowsOnlyFavorites() {
        let app = launchApp()
        XCTAssertTrue(app.buttons["home.arrange"].waitForExistence(timeout: 5))
        markFavorite("waze", in: app)
        app.buttons["home.filter.favorites"].tap()
        XCTAssertTrue(app.buttons["tile.waze"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["tile.youtube"].exists)
    }

    @MainActor
    func testVideoAsksForParkedConfirmation() {
        let app = launchApp()
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.staticTexts["השירות מיועד לשימוש כשהרכב חונה"].waitForExistence(timeout: 3))
        // Not driving: the driver question is never asked.
        XCTAssertFalse(app.staticTexts["driver.question"].exists)
        // From iOS 26 the dialog may appear as a popover without a Cancel button.
        if app.buttons["ביטול"].exists {
            app.buttons["ביטול"].tap()
        }
    }

    @MainActor
    func testHidingAServiceRemovesItsTile() {
        let app = launchApp()
        XCTAssertTrue(app.buttons["home.arrange"].waitForExistence(timeout: 5))
        markFavorite("waze", in: app)
        app.buttons["home.arrange"].tap()
        app.buttons["arrange.visibility.tiktok"].tap()
        app.buttons["arrange.done"].tap()
        XCTAssertTrue(app.buttons["tile.waze"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["tile.tiktok"].exists)
    }

    @MainActor
    func testResetLayoutRestoresHiddenServicesAndKeepsFavorites() {
        let app = launchApp()
        XCTAssertTrue(app.buttons["home.arrange"].waitForExistence(timeout: 5))
        // Establish the favorite explicitly; the assertion below verifies that
        // resetting layout restores visibility without clearing favorites.
        markFavorite("waze", in: app)
        app.buttons["home.arrange"].tap()
        app.buttons["arrange.visibility.tiktok"].tap()
        app.buttons["arrange.done"].tap()
        XCTAssertFalse(app.buttons["tile.tiktok"].exists)

        app.buttons["home.arrange"].tap()
        app.buttons["arrange.reset"].tap()
        app.buttons["arrange.done"].tap()
        XCTAssertTrue(app.buttons["tile.tiktok"].waitForExistence(timeout: 3))
        app.buttons["home.filter.favorites"].tap()
        XCTAssertTrue(app.buttons["tile.waze"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["tile.youtube"].exists)
    }

    @MainActor
    func testSettingsPreferencesPersistWhenSheetIsReopened() {
        let app = launchApp()
        XCTAssertTrue(app.descendants(matching: .any)["home.clock"].waitForExistence(timeout: 5))
        app.buttons["home.settings"].tap()

        let showClock = app.switches["settings.showClock"]
        XCTAssertTrue(showClock.waitForExistence(timeout: 3))
        XCTAssertEqual(showClock.value as? String, "1")
        toggle(showClock)
        assertSwitch(showClock, shows: "0")

        app.buttons["settings.done"].tap()
        XCTAssertFalse(app.descendants(matching: .any)["home.clock"].exists)
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.switches["settings.showClock"].waitForExistence(timeout: 3))
        assertSwitch(app.switches["settings.showClock"], shows: "0")
    }

    @MainActor
    func testEmptyFavoritesOffersShowAll() {
        let app = launchApp()
        XCTAssertTrue(app.buttons["home.filter.favorites"].waitForExistence(timeout: 5))
        app.buttons["home.filter.favorites"].tap()
        XCTAssertTrue(app.staticTexts["home.empty"].waitForExistence(timeout: 3))
        app.buttons["empty.showAll"].tap()
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testHidingEveryServiceShowsAWayBack() {
        let app = launchApp()
        app.buttons["home.arrange"].tap()
        for id in serviceIDs {
            app.buttons["arrange.visibility.\(id)"].tap()
        }
        app.buttons["arrange.done"].tap()
        XCTAssertTrue(app.staticTexts["home.empty"].waitForExistence(timeout: 3))
        app.buttons["empty.arrange"].tap()
        XCTAssertTrue(app.buttons["arrange.reset"].waitForExistence(timeout: 3))
        app.buttons["arrange.reset"].tap()
        app.buttons["arrange.done"].tap()
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testSettingsOpenAndClose() {
        let app = launchApp()
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 3))
        app.buttons["settings.done"].tap()
        XCTAssertTrue(app.buttons["tile.waze"].waitForExistence(timeout: 3))
    }

    // MARK: Driving

    /// The title of the driving-safety sheet's "blocked" step.
    @MainActor
    private func assertSafetyTitle(_ expected: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let title = app.staticTexts["safety.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 3), "No safety screen", file: file, line: line)
        XCTAssertEqual(title.label, expected, file: file, line: line)
    }

    /// Closes the driving-safety sheet and waits until it is gone. A shared CI
    /// simulator can stall for seconds (run 26: one 3-second wait ran out while
    /// the same steps took about 20 seconds per design on the retry), so the
    /// sheet gets 8 seconds to slide away.
    @MainActor
    private func closeSafetySheet(_ app: XCUIApplication) {
        app.buttons["safety.close"].tap()
        XCTAssertTrue(app.buttons["safety.close"].waitForNonExistence(timeout: 8))
    }

    /// The last address the test opener was asked to open ("none" before any).
    /// The app draws it as an invisible text only in UI-test mode.
    @MainActor
    private func lastOpened(_ app: XCUIApplication) -> String {
        let probe = app.descendants(matching: .any)["uitest.lastOpened"]
        return probe.exists ? probe.label : "missing"
    }

    /// Proof that a service really opened: the test opener received its address.
    @MainActor
    private func assertOpened(_ fragment: String, in app: XCUIApplication, timeout: TimeInterval = 8,
                              file: StaticString = #filePath, line: UInt = #line) {
        let probe = app.descendants(matching: .any)["uitest.lastOpened"]
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND label CONTAINS %@", fragment), object: probe)
        let result = XCTWaiter().wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "Expected \(fragment) to open, last opened: \(lastOpened(app))", file: file, line: line)
    }

    /// A video tile is drawn unlocked: its VoiceOver value no longer says "locked while driving".
    @MainActor
    private func assertUnlocked(_ id: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let value = (app.buttons["tile.\(id)"].value as? String) ?? ""
        XCTAssertFalse(value.contains("נעול"), "\(id) is still drawn locked: \(value)", file: file, line: line)
    }

    /// "Yes, I am the driver": video stays blocked and navigation is offered.
    @MainActor
    func testVideoIsBlockedWhileDriving() {
        let app = launchApp(driving: true)
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.staticTexts["driver.question"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["השירות מיועד לשימוש כשהרכב חונה"].exists)
        app.buttons["driver.yes"].tap()

        assertSafetyTitle("וידאו חסום בזמן נסיעה", in: app)
        XCTAssertTrue(app.buttons["safety.navigate.waze"].exists)
        closeSafetySheet(app)
        XCTAssertTrue(app.buttons["tile.youtube"].exists)

        // Not asked again during the same drive.
        app.buttons["tile.netflix"].tap()
        assertSafetyTitle("וידאו חסום בזמן נסיעה", in: app)
        XCTAssertFalse(app.staticTexts["driver.question"].exists)
        closeSafetySheet(app)
        // The driver opened nothing.
        XCTAssertEqual(lastOpened(app), "none")
    }

    @MainActor
    func testNavigationStillOpensWhileDriving() {
        let app = launchApp(driving: true)
        app.buttons["tile.waze"].tap()
        // The UI-test opener "succeeds" without leaving the app: no question, no alert, no dialog.
        XCTAssertFalse(app.staticTexts["driver.question"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.alerts.firstMatch.exists)
        XCTAssertFalse(app.staticTexts["השירות מיועד לשימוש כשהרכב חונה"].exists)

        // Prove the drive was really simulated, so this test cannot pass by accident:
        // in the same launch, video must ask "are you the driver?".
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.staticTexts["driver.question"].waitForExistence(timeout: 5))
        app.buttons["driver.cancel"].tap()
        XCTAssertTrue(app.buttons["driver.cancel"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["tile.youtube"].exists)
    }

    /// "No, I am a passenger": one confirmation, then the tapped video opens,
    /// every other service opens without a question, and "I am the driver"
    /// locks video again at once (owner decision of 2026-12-12).
    @MainActor
    func testPassengerOpensVideoWhileDriving() {
        let app = launchApp(driving: true)
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 8))
        XCTAssertEqual(lastOpened(app), "none")
        // Before the answer the driver's rule applies: video is drawn locked.
        XCTAssertTrue(((app.buttons["tile.youtube"].value as? String) ?? "").contains("נעול"))
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.staticTexts["driver.question"].waitForExistence(timeout: 3))
        app.buttons["driver.no"].tap()

        XCTAssertTrue(app.staticTexts["passenger.title"].waitForExistence(timeout: 3))
        app.buttons["passenger.confirm"].tap()
        XCTAssertTrue(app.buttons["passenger.confirm"].waitForNonExistence(timeout: 8))
        assertOpened("youtube", in: app)
        XCTAssertFalse(app.staticTexts["safety.title"].exists)

        // Passenger mode is visible and video is drawn unlocked.
        XCTAssertTrue(app.descendants(matching: .any)["passenger.badge"].waitForExistence(timeout: 3))
        for id in ["youtube", "tiktok", "netflix", "channel13"] {
            assertUnlocked(id, in: app)
        }

        // The other video services open with no question and no safety screen.
        for (id, fragment) in [("tiktok", "tiktok"), ("netflix", "netflix"), ("channel13", "13tv")] {
            app.buttons["tile.\(id)"].tap()
            assertOpened(fragment, in: app)
            XCTAssertFalse(app.staticTexts["driver.question"].exists, "\(id) asked again")
            XCTAssertFalse(app.staticTexts["safety.title"].exists, "\(id) showed a safety screen")
        }

        // "I am the driver": passenger mode ends and video is blocked without asking again.
        app.buttons["passenger.end"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["passenger.badge"].waitForNonExistence(timeout: 3))
        app.buttons["tile.youtube"].tap()
        assertSafetyTitle("וידאו חסום בזמן נסיעה", in: app)
        XCTAssertFalse(app.staticTexts["driver.question"].exists)
        closeSafetySheet(app)
        XCTAssertTrue(lastOpened(app).contains("13tv"), "Something opened after \"I am the driver\": \(lastOpened(app))")
    }

    @MainActor
    func testCancellingThePassengerConfirmationOpensNothing() {
        let app = launchApp(driving: true)
        app.buttons["tile.netflix"].tap()
        XCTAssertTrue(app.staticTexts["driver.question"].waitForExistence(timeout: 3))
        app.buttons["driver.no"].tap()
        XCTAssertTrue(app.staticTexts["passenger.title"].waitForExistence(timeout: 3))
        app.buttons["passenger.cancel"].tap()
        XCTAssertTrue(app.buttons["passenger.cancel"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["tile.netflix"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["passenger.badge"].exists)
        XCTAssertEqual(lastOpened(app), "none")
    }

    /// With the question turned off, everyone is the driver, as in 0.1.x.
    @MainActor
    func testDriverQuestionCanBeTurnedOff() {
        let app = launchApp(driving: true)
        app.buttons["home.settings"].tap()
        let asks = app.switches["settings.asksIfDriver"]
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 3))
        scrollTo(asks, in: app)
        XCTAssertEqual(asks.value as? String, "1")
        toggle(asks)
        assertSwitch(asks, shows: "0")
        app.buttons["settings.done"].tap()

        app.buttons["tile.youtube"].tap()
        assertSafetyTitle("וידאו חסום בזמן נסיעה", in: app)
        XCTAssertFalse(app.staticTexts["driver.question"].exists)
        closeSafetySheet(app)
    }

    // MARK: Designs

    @MainActor
    private func openThemePicker(_ app: XCUIApplication) {
        app.buttons["home.settings"].tap()
        let row = app.buttons["settings.theme"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.tap()
        XCTAssertTrue(app.buttons["theme.noir"].waitForExistence(timeout: 3))
    }

    @MainActor
    private func closeThemePicker(_ app: XCUIApplication) {
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 3))
        app.buttons["settings.done"].tap()
    }

    @MainActor
    private func settingsThemeRowShows(_ name: String, in app: XCUIApplication) -> Bool {
        let row = app.buttons["settings.theme"]
        let text = row.label + " " + ((row.value as? String) ?? "")
        return text.contains(name) || app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch.exists
    }

    @MainActor
    func testThemePickerShowsFourDesignsWithNoirSelected() {
        let app = launchApp()
        openThemePicker(app)
        for id in ["noir", "grandTouring", "corsa", "pure"] {
            XCTAssertTrue(app.buttons["theme.\(id)"].exists, "Missing design \(id)")
        }
        XCTAssertTrue(app.buttons["theme.noir"].isSelected)
        XCTAssertFalse(app.buttons["theme.corsa"].isSelected)
    }

    @MainActor
    func testChoosingADesignAppliesAtOnce() {
        let app = launchApp()
        openThemePicker(app)
        app.buttons["theme.corsa"].tap()
        XCTAssertTrue(app.buttons["theme.corsa"].isSelected)
        XCTAssertFalse(app.buttons["theme.noir"].isSelected)
        closeThemePicker(app)
        XCTAssertTrue(app.descendants(matching: .any)["home.layout.corsa"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["home.layout.noir"].exists)
        XCTAssertTrue(app.buttons["tile.youtube"].exists)
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.theme"].waitForExistence(timeout: 3))
        XCTAssertTrue(settingsThemeRowShows("Corsa", in: app))
    }

    private let themeIDs = ["noir", "grandTouring", "corsa", "pure"]

    /// Each design has its own layout and shows the same six services.
    /// Parked state unknown: video asks to confirm the car is parked in every design.
    @MainActor
    func testEveryDesignShowsAllServicesAndAsksForParkedConfirmation() {
        for theme in themeIDs {
            let app = launchApp(extra: ["-uiTestingTheme", theme])
            XCTAssertTrue(app.descendants(matching: .any)["home.layout.\(theme)"].waitForExistence(timeout: 8), "Design \(theme) did not load")
            for other in themeIDs where other != theme {
                XCTAssertFalse(app.descendants(matching: .any)["home.layout.\(other)"].exists, "\(theme) shows the \(other) layout")
            }
            for id in serviceIDs {
                XCTAssertTrue(app.buttons["tile.\(id)"].exists, "Missing \(id) in design \(theme)")
            }
            XCTAssertTrue(app.buttons["home.settings"].exists)
            XCTAssertTrue(app.buttons["home.arrange"].exists)

            app.buttons["tile.netflix"].tap()
            XCTAssertTrue(app.staticTexts["השירות מיועד לשימוש כשהרכב חונה"].waitForExistence(timeout: 3), "No parked confirmation in \(theme)")
            if app.buttons["ביטול"].exists {
                app.buttons["ביטול"].tap()
            }
            app.terminate()
        }
    }

    /// While driving, every design asks the same question, blocks video the
    /// same way and still opens navigation.
    @MainActor
    func testEveryDesignKeepsTheSameDrivingSafety() {
        for theme in themeIDs {
            let app = launchApp(driving: true, extra: ["-uiTestingTheme", theme])
            XCTAssertTrue(app.descendants(matching: .any)["home.layout.\(theme)"].waitForExistence(timeout: 8), "Design \(theme) did not load")

            app.buttons["tile.waze"].tap()
            XCTAssertFalse(app.staticTexts["driver.question"].waitForExistence(timeout: 2), "Navigation asked in \(theme)")

            app.buttons["tile.youtube"].tap()
            XCTAssertTrue(app.staticTexts["driver.question"].waitForExistence(timeout: 3), "No driver question in \(theme)")
            app.buttons["driver.yes"].tap()
            assertSafetyTitle("וידאו חסום בזמן נסיעה", in: app)
            closeSafetySheet(app)

            app.buttons["tile.channel13"].tap()
            assertSafetyTitle("וידאו חסום בזמן נסיעה", in: app)
            closeSafetySheet(app)
            app.terminate()
        }
    }

    /// "No, I am a passenger" in every design: the same confirmation, video
    /// opens, the tiles are drawn unlocked, and "I am the driver" locks again.
    @MainActor
    func testEveryDesignOpensVideoForPassengers() {
        for theme in themeIDs {
            let app = launchApp(driving: true, extra: ["-uiTestingTheme", theme])
            XCTAssertTrue(app.descendants(matching: .any)["home.layout.\(theme)"].waitForExistence(timeout: 8), "Design \(theme) did not load")

            app.buttons["tile.netflix"].tap()
            XCTAssertTrue(app.staticTexts["driver.question"].waitForExistence(timeout: 3), "No driver question in \(theme)")
            app.buttons["driver.no"].tap()
            XCTAssertTrue(app.staticTexts["passenger.title"].waitForExistence(timeout: 3), "No passenger confirmation in \(theme)")
            app.buttons["passenger.confirm"].tap()
            XCTAssertTrue(app.buttons["passenger.confirm"].waitForNonExistence(timeout: 8), "Passenger confirmation stayed open in \(theme)")
            assertOpened("netflix", in: app)

            XCTAssertTrue(app.descendants(matching: .any)["passenger.badge"].waitForExistence(timeout: 3), "No passenger badge in \(theme)")
            assertUnlocked("youtube", in: app)
            // The next video opens without asking again.
            app.buttons["tile.youtube"].tap()
            assertOpened("youtube", in: app)
            XCTAssertFalse(app.staticTexts["driver.question"].exists, "Asked again in \(theme)")
            XCTAssertFalse(app.staticTexts["safety.title"].exists, "Safety screen for a passenger in \(theme)")

            // "I am the driver" ends passenger mode and video is blocked again.
            app.buttons["passenger.end"].tap()
            XCTAssertTrue(app.descendants(matching: .any)["passenger.badge"].waitForNonExistence(timeout: 3), "Passenger mode did not end in \(theme)")
            app.buttons["tile.channel13"].tap()
            assertSafetyTitle("וידאו חסום בזמן נסיעה", in: app)
            closeSafetySheet(app)
            XCTAssertTrue(lastOpened(app).contains("youtube"), "Something opened for the driver in \(theme): \(lastOpened(app))")
            app.terminate()
        }
    }

    /// Fresh install opens in design 1; a chosen design survives closing the app.
    @MainActor
    func testChosenDesignSurvivesRelaunch() {
        var app = launchApp(extra: ["-uiTestingPersistent", "-uiTestingResetStore"])
        XCTAssertTrue(app.descendants(matching: .any)["home.layout.noir"].waitForExistence(timeout: 8))
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.theme"].waitForExistence(timeout: 3))
        XCTAssertTrue(settingsThemeRowShows("Noir", in: app))
        app.buttons["settings.theme"].tap()
        XCTAssertTrue(app.buttons["theme.pure"].waitForExistence(timeout: 3))
        app.buttons["theme.pure"].tap()
        closeThemePicker(app)
        app.terminate()

        app = launchApp(extra: ["-uiTestingPersistent"])
        XCTAssertTrue(app.descendants(matching: .any)["home.layout.pure"].waitForExistence(timeout: 8))
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.theme"].waitForExistence(timeout: 5))
        XCTAssertTrue(settingsThemeRowShows("Pure", in: app))
        app.buttons["settings.theme"].tap()
        XCTAssertTrue(app.buttons["theme.pure"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["theme.pure"].isSelected)
    }
}
