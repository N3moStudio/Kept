import XCTest

final class DesignStudyTests: KeptUITestCase {
    @MainActor func testGrid() { shoot("grid", theme: "kado") }
    @MainActor func testRings() { shoot("rings", theme: "tide") }
    @MainActor func testDays() { shoot("days", theme: "iris") }
    @MainActor func testComparison() { shoot("comparison", theme: "ember") }

    @MainActor private func shoot(_ style: String, theme: String) {
        executionTimeAllowance = 900
        let app = launchApp(seedProduction: true, locale: "en_US", seedForScreenshots: true, habitTheme: theme, seedTimeSince: true, study: style)
        func shot(_ key: String) {
            RunLoop.current.run(until: Date().addingTimeInterval(1.3))
            capture(app, "study-" + key)
        }
        func review(_ prefix: String) {
            tapTab(.overview, in: app)
            let entry = app.buttons["overview.weeklyReview"].firstMatch
            XCTAssertTrue(entry.waitForExistence(timeout: 20))
            shot(prefix + "overview")
            entry.tap()
            let done = app.buttons["weeklyReview.done"].firstMatch
            XCTAssertTrue(done.waitForExistence(timeout: 20))
            shot(prefix + "week")
            if prefix.isEmpty {
                app.swipeUp()
                shot("lower")
            }
            done.tap()
        }
        waitForTodayRows(in: app)
        shot("today")
        tapTab(.settings, in: app)
        let row = app.descendants(matching: .any)[AccessibilityID.Settings.appearanceRow].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        shot("settings")
        row.tap()
        let display = app.segmentedControls["appearance.display"]
        XCTAssertTrue(display.waitForExistence(timeout: 20))
        shot("appearance")
        tapTab(.timeSince, in: app)
        shot("trackers")
        review("")
        openSettingsPage(AccessibilityID.Settings.appearanceRow, in: app)
        XCTAssertTrue(display.waitForExistence(timeout: 20))
        display.buttons["Light"].tap()
        shot("lightpicker")
        tapTab(.today, in: app)
        shot("light")
        if style != "grid" {
            openSettingsPage(AccessibilityID.Settings.appearanceRow, in: app)
            display.buttons["Dark"].tap()
            let kept = app.buttons[AccessibilityID.Settings.habitThemeRow("kado")].firstMatch
            XCTAssertTrue(kept.waitForExistence(timeout: 15))
            kept.tap()
            review("neutral")
        }
    }
}
