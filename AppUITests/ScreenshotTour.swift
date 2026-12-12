import UIKit
import XCTest

/// A guided tour of the app that saves real screenshots for people to look at.
/// It is not a regular test: it only checks that each screen appeared.
///
/// It runs only when NIV_SCREENSHOT_DIR is set. scripts/ci-screenshots.sh sets it
/// (through TEST_RUNNER_NIV_SCREENSHOT_DIR) and records the simulator screen
/// meanwhile. In the normal test run it is skipped.
final class ScreenshotTour: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Hebrew and an Israeli locale, as on the owner's iPhone.
    @MainActor
    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments + ["-AppleLanguages", "(he)", "-AppleLocale", "he_IL"]
        app.launch()
        return app
    }

    /// Waits without touching the app: lets animations settle, and gives the
    /// screen recording a moment on every screen.
    private func pause(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }

    @MainActor
    private func snap(_ name: String, to directory: URL) throws {
        pause(1.5)
        let screenshot = XCUIScreen.main.screenshot()
        try screenshot.pngRepresentation.write(to: directory.appendingPathComponent(name + ".png"))
        // Also kept in the result bundle, in case the folder cannot be written.
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Waits until the in-app browser shows a page rather than a blank screen, for
    /// up to `timeout` seconds: a page from the internet can take a while on the CI
    /// simulator. The log says how long it took, or that the page stayed blank.
    @MainActor
    private func waitForPageContent(_ label: String, timeout: TimeInterval = 45) {
        pause(3) // the browser slides in first; until then the home screen is showing
        let start = Date()
        while Date().timeIntervalSince(start) < timeout {
            if screenHasContent() {
                print("ScreenshotTour: \(label) page content after \(Int(Date().timeIntervalSince(start)) + 3) s")
                pause(3) // the rest of the page (images, fonts) arrives
                return
            }
            pause(2)
        }
        print("ScreenshotTour: \(label) page still blank after \(Int(timeout) + 3) s")
    }

    /// True when the middle half of the screen, below the browser bar and above
    /// its toolbar, has more than a few distinct colors (a blank page has one).
    @MainActor
    private func screenHasContent() -> Bool {
        guard let image = XCUIScreen.main.screenshot().image.cgImage else { return true }
        // Draw the screen into a small RGBA grid, so that sampling does not depend
        // on the screenshot's own pixel format.
        let width = 24, height = 48
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return true }
        var colors = Set<Int>()
        for row in (height / 4)..<(height * 3 / 4) {
            for column in 0..<width {
                let i = (row * width + column) * 4
                // 32 levels per channel, so that a soft gradient is not counted as content.
                colors.insert(Int(pixels[i] >> 3) << 10 | Int(pixels[i + 1] >> 3) << 5 | Int(pixels[i + 2] >> 3))
            }
        }
        return colors.count > 6
    }

    @MainActor
    func testTour() throws {
        let path = ProcessInfo.processInfo.environment["NIV_SCREENSHOT_DIR"] ?? ""
        try XCTSkipIf(path.isEmpty, "The screenshot tour runs only from scripts/ci-screenshots.sh")
        let dir = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        // Test mode: clean settings, no app switching, no motion sensor.
        var app = launch(["-uiTesting"])
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 15))
        try snap("01-home", to: dir)

        // All six services with their icons, the safety notice and the version line.
        app.swipeUp()
        XCTAssertTrue(app.buttons["tile.channel13"].waitForExistence(timeout: 5))
        try snap("02-home-all-services", to: dir)
        app.swipeDown()

        // Arrange screen: every service with its icon, favorite and visibility buttons.
        app.buttons["home.arrange"].tap()
        XCTAssertTrue(app.buttons["arrange.done"].waitForExistence(timeout: 5))
        try snap("03-arrange-services", to: dir)
        app.buttons["arrange.done"].tap()

        // Favorites before anything is marked: the empty state.
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 5))
        app.buttons["מועדפים ★"].tap()
        XCTAssertTrue(app.staticTexts["home.empty"].waitForExistence(timeout: 5))
        try snap("04-favorites-empty", to: dir)
        app.buttons["הכול"].tap()

        // Mark Waze and Google Maps, then show favorites only.
        XCTAssertTrue(app.buttons["favorite.waze"].waitForExistence(timeout: 5))
        app.buttons["favorite.waze"].tap()
        app.buttons["favorite.maps"].tap()
        try snap("05-home-favorites-marked", to: dir)
        app.buttons["מועדפים ★"].tap()
        XCTAssertTrue(app.buttons["tile.maps"].waitForExistence(timeout: 5))
        try snap("06-favorites", to: dir)
        app.buttons["הכול"].tap()

        // Settings, top and bottom. The bottom shows the app version.
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 5))
        try snap("07-settings", to: dir)
        let form = app.collectionViews.firstMatch
        (form.exists ? form : app).swipeUp()
        try snap("08-settings-version", to: dir)
        app.buttons["settings.done"].tap()

        // Video while not driving: the app asks to confirm that the car is parked.
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 5))
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.staticTexts["השירות מיועד לשימוש כשהרכב חונה"].waitForExistence(timeout: 5))
        try snap("09-safety-confirm-parked", to: dir)

        // Video while driving (a simulated drive): blocked.
        app = launch(["-uiTesting", "-uiTestingDriving"])
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 15))
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.alerts["וידאו חסום בזמן נסיעה"].waitForExistence(timeout: 5))
        try snap("10-safety-video-blocked-while-driving", to: dir)
        app.alerts.buttons["הבנתי"].tap()

        // Normal mode, the real in-app browser. Waze is not installed on the
        // simulator, so its page opens inside NIV CAR MEDIA, as on a phone without Waze.
        app = launch([])
        XCTAssertTrue(app.buttons["tile.waze"].waitForExistence(timeout: 15))
        app.buttons["tile.waze"].tap()
        waitForPageContent("Waze")
        try snap("11-in-app-browser-waze", to: dir)

        // Normal mode, video: confirm that the car is parked, then YouTube opens
        // in the in-app browser (the YouTube app is not installed either).
        app = launch([])
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 15))
        app.buttons["tile.youtube"].tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "אני מאשר שהרכב חונה")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        try snap("12-safety-confirm-parked-youtube", to: dir)
        confirm.tap()
        waitForPageContent("YouTube")
        try snap("13-in-app-browser-youtube", to: dir)
    }
}
