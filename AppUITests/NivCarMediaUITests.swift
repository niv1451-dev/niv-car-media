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
    private func launchApp(driving: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + (driving ? ["-uiTestingDriving"] : [])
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
        XCTAssertTrue(app.segmentedControls["home.filter"].exists)
        for id in serviceIDs {
            XCTAssertTrue(app.buttons["tile.\(id)"].exists, "Missing tile \(id) in supported layout")
        }
    }

    @MainActor
    func testFavoritesFilterShowsOnlyFavorites() {
        let app = launchApp()
        app.buttons["favorite.waze"].tap()
        app.buttons["מועדפים ★"].tap()
        XCTAssertTrue(app.buttons["tile.waze"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["tile.youtube"].exists)
    }

    @MainActor
    func testVideoAsksForParkedConfirmation() {
        let app = launchApp()
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.staticTexts["השירות מיועד לשימוש כשהרכב חונה"].waitForExistence(timeout: 3))
        // From iOS 26 the dialog may appear as a popover without a Cancel button.
        if app.buttons["ביטול"].exists {
            app.buttons["ביטול"].tap()
        }
    }

    @MainActor
    func testHidingAServiceRemovesItsTile() {
        let app = launchApp()
        app.buttons["favorite.waze"].tap()
        app.buttons["home.arrange"].tap()
        app.buttons["arrange.visibility.tiktok"].tap()
        app.buttons["arrange.done"].tap()
        XCTAssertTrue(app.buttons["tile.waze"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["tile.tiktok"].exists)
    }

    @MainActor
    func testResetLayoutRestoresHiddenServicesAndKeepsFavorites() {
        let app = launchApp()
        // Establish the favorite explicitly; the assertion below verifies that
        // resetting layout restores visibility without clearing favorites.
        app.buttons["favorite.waze"].tap()
        app.buttons["home.arrange"].tap()
        app.buttons["arrange.visibility.tiktok"].tap()
        app.buttons["arrange.done"].tap()
        XCTAssertFalse(app.buttons["tile.tiktok"].exists)

        app.buttons["home.arrange"].tap()
        app.buttons["arrange.reset"].tap()
        app.buttons["arrange.done"].tap()
        XCTAssertTrue(app.buttons["tile.tiktok"].waitForExistence(timeout: 3))
        app.buttons["מועדפים ★"].tap()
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
        XCTAssertEqual(showClock.value as? String, "0")

        app.buttons["settings.done"].tap()
        XCTAssertFalse(app.descendants(matching: .any)["home.clock"].exists)
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.switches["settings.showClock"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.switches["settings.showClock"].value as? String, "0")
    }

    @MainActor
    func testVideoIsBlockedWhileDriving() {
        let app = launchApp(driving: true)
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.alerts["וידאו חסום בזמן נסיעה"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["השירות מיועד לשימוש כשהרכב חונה"].exists)
        app.alerts.buttons["הבנתי"].tap()
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testNavigationStillOpensWhileDriving() {
        let app = launchApp(driving: true)
        app.buttons["tile.waze"].tap()
        // The UI-test opener "succeeds" without leaving the app: no alert, no dialog.
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 2))
        XCTAssertFalse(app.staticTexts["השירות מיועד לשימוש כשהרכב חונה"].exists)

        // Prove the drive was really simulated, so this test cannot pass by accident:
        // in the same launch, video must be blocked. (A whole-screen label/value search
        // in the settings sheet did this before, but it timed out on slow iPad simulators.)
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.alerts["וידאו חסום בזמן נסיעה"].waitForExistence(timeout: 5))
        app.alerts.buttons["הבנתי"].tap()
    }

    @MainActor
    func testEmptyFavoritesOffersShowAll() {
        let app = launchApp()
        app.buttons["מועדפים ★"].tap()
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
        // The first tile: always on screen, even on small phones where the lazy grid
        // has not created the last tiles yet.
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
}
