import XCTest

final class ReviewReportUITests: KeptUITestCase {
    @MainActor
    private func openWeek(_ app: XCUIApplication) {
        tapTab(.overview, in: app)
        let review = app.buttons["overview.weeklyReview"]
        XCTAssertTrue(review.waitForExistence(timeout: 10))
        review.tap()
        XCTAssertTrue(app.buttons["weeklyReview.done"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testReviewOpensHabitAndTrackerEvidence() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true, seedTimeSince: true)
        openWeek(app)
        for kind in ["habit", "tracker"] {
            let row = elements(withIdentifierPrefix: "weeklyReview.\(kind).", in: app).firstMatch
            scrollTo(row, in: app)
            XCTAssertGreaterThanOrEqual(row.frame.height, 44)
            row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            let detail = app.descendants(matching: .any)["weeklyReview.\(kind)Detail"].firstMatch
            XCTAssertTrue(detail.waitForExistence(timeout: 10))
            goBack(in: app)
        }
        app.buttons["weeklyReview.done"].tap()
        XCTAssertTrue(app.buttons["overview.weeklyReview"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testReportSelectionPrivacyAndShareSheet() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true, seedTimeSince: true)
        openWeek(app)
        let report = app.buttons["weeklyReview.shareReport"]
        scrollTo(report, in: app)
        report.tap()
        let share = app.buttons["report.export"]
        XCTAssertTrue(share.waitForExistence(timeout: 10))
        XCTAssertFalse(share.isEnabled)
        let notes = app.switches["report.includeNotes"].firstMatch
        XCTAssertEqual(notes.value as? String, "0")
        app.buttons["30 days"].tap()
        app.buttons["90 days"].tap()
        app.buttons["report.selectAll"].tap()
        XCTAssertTrue(share.isEnabled)
        share.tap()
        // The system share extension can expose actions as cells or buttons.
        // Resolve a single snapshot instead of blocking on three remote queries.
        let sheet = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier IN %@ OR label IN %@",
            ["report.activitySheet", "ActivityListView"], ["Copy", "Save to Files"]
        )).firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 60), app.debugDescription)
        XCTAssertFalse(app.alerts["Couldn't share the report"].exists)
        capture(app, "report-share-sheet")
    }

    @MainActor
    func testEmptyReviewCanOpenReportWithoutSharingAnything() {
        let app = launchApp()
        openWeek(app)
        app.buttons["weeklyReview.shareReport"].tap()
        let share = app.buttons["report.export"]
        XCTAssertTrue(share.waitForExistence(timeout: 10))
        XCTAssertFalse(share.isEnabled)
    }
}
