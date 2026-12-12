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

    /// The four designs, in the order of the design picker.
    private let designs = ["noir", "grandTouring", "corsa", "pure"]

    /// Picks a design in Settings > Design and returns to the home screen.
    @MainActor
    private func switchDesign(_ app: XCUIApplication, to design: String) {
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.theme"].waitForExistence(timeout: 5))
        app.buttons["settings.theme"].tap()
        XCTAssertTrue(app.buttons["theme.\(design)"].waitForExistence(timeout: 5))
        app.buttons["theme.\(design)"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 5))
        app.buttons["settings.done"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["home.layout.\(design)"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testTour() throws {
        let path = ProcessInfo.processInfo.environment["NIV_SCREENSHOT_DIR"] ?? ""
        try XCTSkipIf(path.isEmpty, "The screenshot tour runs only from scripts/ci-screenshots.sh")
        let dir = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        // Every design, parked state unknown and while driving (a simulated drive).
        // Test mode: clean settings, no app switching, no motion sensor.
        var app: XCUIApplication
        var number = 1
        for design in designs {
            app = launch(["-uiTesting", "-uiTestingTheme", design])
            XCTAssertTrue(app.descendants(matching: .any)["home.layout.\(design)"].waitForExistence(timeout: 15))
            try snap(String(format: "%02d-%@-home", number, design), to: dir)
            app = launch(["-uiTesting", "-uiTestingDriving", "-uiTestingTheme", design])
            XCTAssertTrue(app.descendants(matching: .any)["home.layout.\(design)"].waitForExistence(timeout: 15))
            try snap(String(format: "%02d-%@-driving", number + 1, design), to: dir)
            number += 2
        }

        // Design 1, the default: the rest of the home screen, settings and the picker.
        app = launch(["-uiTesting"])
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 15))
        app.swipeUp()
        XCTAssertTrue(app.buttons["tile.channel13"].waitForExistence(timeout: 5))
        try snap("09-noir-home-bottom", to: dir)
        app.swipeDown()

        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 5))
        try snap("10-settings", to: dir)
        app.buttons["settings.theme"].tap()
        XCTAssertTrue(app.buttons["theme.noir"].waitForExistence(timeout: 5))
        try snap("11-design-picker", to: dir)
        app.swipeUp()
        try snap("12-design-picker-bottom", to: dir)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 5))
        let form = app.collectionViews.firstMatch
        (form.exists ? form : app).swipeUp()
        try snap("13-settings-driver-question-and-version", to: dir)
        app.buttons["settings.done"].tap()

        // Arrange screen: every service with its icon, favorite and visibility buttons.
        XCTAssertTrue(app.buttons["home.arrange"].waitForExistence(timeout: 5))
        app.buttons["home.arrange"].tap()
        XCTAssertTrue(app.buttons["arrange.done"].waitForExistence(timeout: 5))
        try snap("14-arrange-services", to: dir)

        // Favorites: none yet, then Waze and Google Maps marked.
        app.buttons["arrange.done"].tap()
        app.buttons["home.filter.favorites"].tap()
        XCTAssertTrue(app.staticTexts["home.empty"].waitForExistence(timeout: 5))
        try snap("15-favorites-empty", to: dir)
        app.buttons["home.filter.all"].tap()
        app.buttons["home.arrange"].tap()
        XCTAssertTrue(app.buttons["arrange.favorite.waze"].waitForExistence(timeout: 5))
        app.buttons["arrange.favorite.waze"].tap()
        app.buttons["arrange.favorite.maps"].tap()
        app.buttons["arrange.done"].tap()
        app.buttons["home.filter.favorites"].tap()
        XCTAssertTrue(app.buttons["tile.maps"].waitForExistence(timeout: 5))
        try snap("16-favorites", to: dir)

        // The same favorites in Grand Touring (its navigation star sits on the
        // icon ring too), then back to design 1 for the next shots.
        switchDesign(app, to: "grandTouring")
        app.buttons["home.filter.favorites"].tap() // sets the filter; tapping again keeps it
        XCTAssertTrue(app.buttons["tile.maps"].waitForExistence(timeout: 5))
        try snap("16b-grandTouring-favorites", to: dir)
        switchDesign(app, to: "noir")
        app.buttons["home.filter.all"].tap()

        // Video while the parked state is unknown: confirm that the car is parked.
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 5))
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.staticTexts["השירות מיועד לשימוש כשהרכב חונה"].waitForExistence(timeout: 5))
        try snap("17-safety-confirm-parked", to: dir)

        // While driving: "are you the driver?", then blocked with navigation offered.
        app = launch(["-uiTesting", "-uiTestingDriving"])
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 15))
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.staticTexts["driver.question"].waitForExistence(timeout: 5))
        try snap("18-driver-question", to: dir)
        app.buttons["driver.yes"].tap()
        XCTAssertTrue(app.staticTexts["safety.title"].waitForExistence(timeout: 5))
        try snap("19-driver-video-blocked", to: dir)
        app.buttons["safety.close"].tap()

        // A passenger, with the real in-app browser and a simulated drive: the
        // confirmation, then YouTube opens (the YouTube app is not installed).
        app = launch(["-uiTesting", "-uiTestingDriving", "-uiTestingRealOpen"])
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 15))
        app.buttons["tile.youtube"].tap()
        XCTAssertTrue(app.buttons["driver.no"].waitForExistence(timeout: 5))
        app.buttons["driver.no"].tap()
        XCTAssertTrue(app.staticTexts["passenger.title"].waitForExistence(timeout: 5))
        try snap("20-passenger-confirm", to: dir)
        app.buttons["passenger.confirm"].tap()
        waitForPageContent("YouTube")
        try snap("21-passenger-youtube-opens-while-driving", to: dir)

        // Passenger mode on the home screen of every design: video unlocked,
        // the passenger bar with "I am the driver" on top.
        for (index, design) in designs.enumerated() {
            app = launch(["-uiTesting", "-uiTestingDriving", "-uiTestingTheme", design])
            XCTAssertTrue(app.buttons["tile.netflix"].waitForExistence(timeout: 15))
            app.buttons["tile.netflix"].tap()
            XCTAssertTrue(app.buttons["driver.no"].waitForExistence(timeout: 5))
            app.buttons["driver.no"].tap()
            XCTAssertTrue(app.buttons["passenger.confirm"].waitForExistence(timeout: 5))
            app.buttons["passenger.confirm"].tap()
            XCTAssertTrue(app.descendants(matching: .any)["passenger.badge"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["passenger.confirm"].waitForNonExistence(timeout: 8))
            pause(1)
            let letter = ["a", "b", "c", "d"][index]
            try snap("22\(letter)-\(design)-passenger", to: dir)
        }

        // The same question in the sport design, to show the sheet follows the design.
        app = launch(["-uiTesting", "-uiTestingDriving", "-uiTestingTheme", "corsa"])
        XCTAssertTrue(app.buttons["tile.netflix"].waitForExistence(timeout: 15))
        app.buttons["tile.netflix"].tap()
        XCTAssertTrue(app.staticTexts["driver.question"].waitForExistence(timeout: 5))
        try snap("23-corsa-driver-question", to: dir)

        // Normal mode, the real in-app browser. Waze is not installed on the
        // simulator, so its page opens inside NIV CAR MEDIA, as on a phone without Waze.
        app = launch([])
        XCTAssertTrue(app.buttons["tile.waze"].waitForExistence(timeout: 15))
        app.buttons["tile.waze"].tap()
        waitForPageContent("Waze")
        try snap("24-in-app-browser-waze", to: dir)

        // Normal mode, video: confirm that the car is parked, then YouTube opens
        // in the in-app browser (the YouTube app is not installed either).
        app = launch([])
        XCTAssertTrue(app.buttons["tile.youtube"].waitForExistence(timeout: 15))
        app.buttons["tile.youtube"].tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "אני מאשר שהרכב חונה")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        waitForPageContent("YouTube")
        try snap("25-in-app-browser-youtube", to: dir)
    }
}
