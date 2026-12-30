import XCTest

final class TrackerInterfaceTests: KeptUITestCase {
    @MainActor func testEditIconAcrossRelaunch() {
        var app = launchApp(seedProduction: true, seedForScreenshots: true, seedTimeSince: true, study: "fixed")
        func openEditor() {
            tapTab(.timeSince, in: app)
            let tracker = elements(withIdentifierPrefix: "timeSince.detail.", in: app).firstMatch
            XCTAssertTrue(tracker.waitForExistence(timeout: 10))
            tracker.tap()
            let menu = app.buttons["timeSince.options"]
            XCTAssertTrue(menu.waitForExistence(timeout: 10))
            menu.tap()
            app.buttons["timeSince.edit"].tap()
            let icon = app.buttons["timeSince.icon"].firstMatch
            XCTAssertTrue(icon.waitForExistence(timeout: 10))
            capture(app, "tracker-edit")
            scrollTo(icon, in: app)
            icon.tap()
            capture(app, "library-open")
            let search = app.searchFields.firstMatch
            XCTAssertTrue(search.waitForExistence(timeout: 10))
            capture(app, "tracker-pick")
            search.tap()
            search.typeText("gaming")
            capture(app, "library-gaming")
        }
        openEditor()
        let choice = app.buttons["library.gamecontroller.fill"].firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 10))
        choice.tap()
        XCTAssertTrue(choice.isSelected)
        capture(app, "tracker-search")
        app.buttons["library.done"].tap()
        let applied = app.buttons["gamecontroller.fill"].firstMatch
        XCTAssertTrue(applied.waitForExistence(timeout: 10))
        XCTAssertTrue(applied.isSelected)
        capture(app, "tracker-applied")
        app.buttons["timeSince.save"].tap()
        XCTAssertTrue(app.buttons["timeSince.options"].waitForExistence(timeout: 10))
        capture(app, "tracker-detail")
        goBack(in: app)
        capture(app, "tracker-list")
        app.terminate()
        app = launchApp(resetState: false, study: "fixed")
        openEditor()
        let restored = app.buttons["library.gamecontroller.fill"].firstMatch
        XCTAssertTrue(restored.waitForExistence(timeout: 10))
        XCTAssertTrue(restored.isSelected)
        capture(app, "tracker-reopened")
    }

    @MainActor func testWeekOpeningDay() {
        let app = launchApp(seedProduction: true, locale: "en_US", seedForScreenshots: true, seedTimeSince: true, study: "fixed")
        waitForTodayRows(in: app)
        app.terminate()
        app.launchArguments.removeAll { ["-uiTestResetState", "-uiTestSeedProduction", "-uiTestSeedForScreenshots", "-uiTestSeedTimeSince"].contains($0) }
        app.launchEnvironment["KEPT_DAY"] = "20"
        app.launch()
        tapTab(.overview, in: app)
        app.buttons["overview.weeklyReview"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["A new week"].waitForExistence(timeout: 10))
        capture(app, "week-first-day")
    }
}
