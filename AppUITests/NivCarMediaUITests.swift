import XCTest

/// Smoke tests for the main flows. Run on a simulator (requires a Mac or CI).
/// The app is launched with `-uiTesting`: in-memory settings and no real app switching.
final class NivCarMediaUITests: XCTestCase {
    private let serviceIDs = ["youtube", "waze", "maps", "tiktok", "netflix", "channel13"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
        return app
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
        app.buttons["home.settings"].tap()

        let showClock = app.switches["settings.showClock"]
        XCTAssertTrue(showClock.waitForExistence(timeout: 3))
        XCTAssertEqual(showClock.value as? String, "1")
        showClock.tap()
        XCTAssertEqual(showClock.value as? String, "0")

        app.buttons["settings.done"].tap()
        app.buttons["home.settings"].tap()
        XCTAssertEqual(app.switches["settings.showClock"].value as? String, "0")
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
