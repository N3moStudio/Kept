import XCTest

final class VacationPlanStudyTests: KeptUITestCase {
    @MainActor private func begin(_ indexes: [Int]) -> XCUIApplication {
        executionTimeAllowance = 900
        let app = launchApp(seedProduction: true, locale: "en_US", seedForScreenshots: true,
                            habitTheme: "kado", seedTimeSince: true, study: "split")
        open(app)
        for index in indexes { tap(app, "plan.pick.\(index)") }
        shot(app, "pick")
        tap(app, "plan.next")
        let mode = app.segmentedControls["plan.mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: 15))
        XCTAssertTrue(mode.buttons["Same dates"].isSelected)
        XCTAssertFalse(mode.buttons["Per habit"].isSelected)
        shot(app, "shared")
        return app
    }
    @MainActor private func open(_ app: XCUIApplication) {
        waitForTodayRows(in: app)
        tapTab(.settings, in: app)
        tap(app, "settings.vacation")
    }
    @MainActor private func tap(_ app: XCUIApplication, _ key: String) {
        let button = app.buttons[key].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 15), key)
        if !button.isHittable { app.swipeUp(velocity: .slow) }
        button.tap()
    }
    @MainActor private func shot(_ app: XCUIApplication, _ key: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(1.1))
        let scenario = name.contains("testTogether") ? "together" : (name.contains("testScheduled") ? "scheduled" : "split")
        capture(app, scenario + "-" + key)
    }
    @MainActor private func nextDay(_ app: XCUIApplication, day: Int) {
        app.terminate()
        app.launchArguments.removeAll { ["-uiTestResetState", "-uiTestSeedProduction",
                                           "-uiTestSeedForScreenshots", "-uiTestSeedTimeSince"].contains($0) }
        app.launchEnvironment["KEPT_DAY"] = String(day)
        app.launch()
        open(app)
    }
    @MainActor private func individual(_ app: XCUIApplication) {
        let control = app.segmentedControls["plan.mode"]
        XCTAssertTrue(control.waitForExistence(timeout: 15))
        control.buttons["Per habit"].tap()
        XCTAssertTrue(control.buttons["Per habit"].isSelected)
    }
    @MainActor func testSplit() {
        let app = begin([1, 2, 3])
        individual(app)
        tap(app, "plan.change.2")
        tap(app, "plan.days.5")
        shot(app, "editor")
        tap(app, "plan.done")
        tap(app, "plan.change.3")
        tap(app, "plan.days.7")
        tap(app, "plan.done")
        shot(app, "review")
        tap(app, "plan.save")
        shot(app, "active")
        for i in [1, 2, 3] { XCTAssertTrue(app.buttons["plan.paused.\(i)"].firstMatch.waitForExistence(timeout: 12)) }
        goBack(in: app)
        shot(app, "status")
        nextDay(app, day: 22)
        shot(app, "tuesday")
        XCTAssertFalse(app.buttons["plan.paused.1"].exists)
        XCTAssertTrue(app.buttons["plan.paused.2"].exists)
        XCTAssertTrue(app.buttons["plan.paused.3"].exists)
        nextDay(app, day: 24)
        shot(app, "thursday")
        XCTAssertFalse(app.buttons["plan.paused.2"].exists)
        XCTAssertTrue(app.buttons["plan.paused.3"].exists)
        nextDay(app, day: 26)
        shot(app, "finished")
        XCTAssertFalse(app.buttons["plan.paused.3"].exists)
        XCTAssertTrue(app.buttons["plan.pick.3"].firstMatch.waitForExistence(timeout: 10))
    }
    @MainActor func testScheduled() {
        let app = begin([1, 2, 3])
        individual(app)
        tap(app, "plan.change.2")
        tap(app, "plan.days.5")
        tap(app, "plan.done")
        tap(app, "plan.change.3")
        tap(app, "plan.tomorrow")
        tap(app, "plan.days.7")
        shot(app, "later")
        tap(app, "plan.done")
        shot(app, "review")
        tap(app, "plan.save")
        shot(app, "active")
        XCTAssertTrue(app.buttons["plan.scheduled.3"].exists)
        XCTAssertFalse(app.buttons["plan.paused.3"].exists)
        goBack(in: app)
        shot(app, "status")
        tap(app, "settings.vacation")
        tap(app, "plan.end.2")
        shot(app, "early")
        XCTAssertFalse(app.buttons["plan.paused.2"].exists)
        XCTAssertTrue(app.buttons["plan.paused.1"].exists)
        tap(app, "plan.resumeAll")
        shot(app, "onlyfuture")
        XCTAssertTrue(app.buttons["plan.scheduled.3"].exists)
        XCTAssertFalse(app.buttons["plan.paused.1"].exists)
        nextDay(app, day: 20)
        shot(app, "sunday")
        XCTAssertTrue(app.buttons["plan.paused.3"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["plan.scheduled.3"].exists)
    }
    @MainActor func testTogether() {
        let app = begin([1, 2, 3])
        tap(app, "plan.save")
        shot(app, "same")
        tap(app, "plan.paused.1")
        shot(app, "change")
        tap(app, "plan.done")
        tap(app, "plan.resumeAll")
        XCTAssertTrue(app.buttons["plan.pick.1"].firstMatch.waitForExistence(timeout: 12))
        goBack(in: app)
        tapTab(.overview, in: app)
        shot(app, "overview")
        tap(app, "overview.weeklyReview")
        shot(app, "week")
        XCTAssertTrue(app.buttons["weeklyReview.done"].firstMatch.waitForExistence(timeout: 15))
    }
}
