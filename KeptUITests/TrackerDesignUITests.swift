import XCTest

final class TrackerDesignUITests: KeptUITestCase {
    @MainActor
    func testFirstUseScreens() {
        let app = launchApp(locale: "en_US")
        let create = app.buttons["Create your first habit"].firstMatch
        XCTAssertTrue(create.waitForExistence(timeout: 12))
        capture(app, "first-today")
        tapTab(.overview, in: app)
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        capture(app, "first-overview")
        tapTab(.timeSince, in: app)
        let start = app.buttons["Start a tracker"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        capture(app, "first-trackers")
        start.tap()
        XCTAssertTrue(app.textFields["timeSince.name"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testCompareFromBothPlaces() {
        let app = launchApp(seedProduction: true, locale: "en_US", seedForScreenshots: true,
                            seedTimeSince: true, study: "intervals")
        waitForTodayRows(in: app)
        tapTab(.overview, in: app)
        let button = app.buttons["overview.weeklyReview"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
        let done = app.buttons["weeklyReview.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        capture(app, "review-week")
        let row = elements(withIdentifierPrefix: "weeklyReview.tracker.", in: app).firstMatch
        scrollTo(row, in: app)
        row.tap()
        let title = app.staticTexts["Between resets"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        capture(app, "review-gaps")
        goBack(in: app)
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        done.tap()
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        tapTab(.timeSince, in: app)
        let tracker = elements(withIdentifierPrefix: "timeSince.detail.", in: app).firstMatch
        XCTAssertTrue(tracker.waitForExistence(timeout: 10))
        capture(app, "review-trackers")
        tracker.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        capture(app, "review-tracker-detail")
    }

    @MainActor
    func testChangeLayoutsAndRelaunch() {
        var app = launchApp(seedProduction: true, locale: "en_US", seedForScreenshots: true, study: "intervals")
        waitForTodayRows(in: app)
        let toggle = app.buttons["today.switchLayout"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        capture(app, "review-grids")
        toggle.tap()
        let day = app.buttons["today.currentDay"]
        XCTAssertTrue(day.waitForExistence(timeout: 10))
        capture(app, "review-compact")
        day.tap()
        let close = app.buttons["today.closeDay"]
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        capture(app, "review-day")
        close.tap()
        app.terminate()
        app = launchApp(resetState: false, locale: "en_US", study: "intervals")
        XCTAssertTrue(app.buttons["today.currentDay"].waitForExistence(timeout: 15))
        app.buttons["today.switchLayout"].tap()
        XCTAssertTrue(app.buttons["today.currentDay"].waitForNonExistence(timeout: 8))
    }

    @MainActor
    func testIconSuggestions() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true, study: "intervals")
        waitForTodayRows(in: app)
        app.buttons[AccessibilityID.Today.newHabitButton].firstMatch.tap()
        let name = app.textFields[AccessibilityID.NewHabit.nameField]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Daily reading\n")
        let book = app.buttons["book.fill"].firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 8))
        XCTAssertTrue(book.isSelected)
        capture(app, "review-habit-suggestion")
        app.buttons[AccessibilityID.NewHabit.cancelButton].firstMatch.tap()
        tapTab(.timeSince, in: app)
        app.buttons["timeSince.new"].tap()
        let field = app.descendants(matching: .any)["timeSince.name"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Nail biting\n")
        let hand = app.buttons["hand.raised.fill"].firstMatch
        XCTAssertTrue(hand.waitForExistence(timeout: 10))
        XCTAssertTrue(hand.isSelected)
        capture(app, "review-tracker-suggestion")
    }

    @MainActor
    func testCancelIconDraftAndEditNameInPlace() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true)
        waitForTodayRows(in: app)
        app.buttons[AccessibilityID.Today.newHabitButton].firstMatch.tap()
        let field = app.textFields[AccessibilityID.NewHabit.nameField]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        let height = field.frame.height
        field.tap()
        field.typeText("Reading")
        XCTAssertEqual(field.frame.height, height, accuracy: 1)
        capture(app, "habit-typing")
        field.typeText("\n")
        let library = app.buttons["habit.allIcons"].firstMatch
        scrollTo(library, in: app)
        library.tap()
        capture(app, "habit-library")
        let star = app.buttons["library.star.fill"].firstMatch
        XCTAssertTrue(star.waitForExistence(timeout: 10))
        star.tap()
        XCTAssertTrue(star.isSelected)
        app.buttons["library.cancel"].tap()
        let book = app.buttons["book.fill"].firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 10))
        XCTAssertTrue(book.isSelected)
        app.buttons[AccessibilityID.NewHabit.cancelButton].firstMatch.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testEditorLargeText() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true, seedTimeSince: true,
                            contentSize: "UICTContentSizeCategoryAccessibilityXXXL")
        waitForTodayRows(in: app)
        tapTab(.timeSince, in: app)
        app.buttons["timeSince.new"].tap()
        let field = app.textFields["timeSince.name"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Reading\n")
        capture(app, "editor-accessibility")
        let library = app.buttons["timeSince.icon"].firstMatch
        scrollTo(library, in: app)
        library.tap()
        capture(app, "library-accessibility")
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 10))
        app.buttons["library.cancel"].tap()
        scrollTo(app.datePickers["timeSince.startTime"].firstMatch, in: app)
        capture(app, "start-accessibility")
    }
}
