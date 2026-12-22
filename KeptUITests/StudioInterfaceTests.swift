import XCTest

final class StudioInterfaceTests: KeptUITestCase {
    @MainActor func testSevenPositionsResetNavigationAndColdRelaunch() {
        executionTimeAllowance = 900
        var app = launchApp(seedProduction: true, seedForScreenshots: true, habitTheme: "glacier")
        openSettingsPage(AccessibilityID.Settings.appearanceRow, in: app)
        let names = ["Ultra compact", "Extra compact", "Compact", "Small", "Standard", "Large", "Largest"]
        let increase = app.buttons["appearance.increase"].firstMatch
        let decrease = app.buttons["appearance.decrease"].firstMatch
        let slider = app.sliders["appearance.interfaceScale"].firstMatch
        let reset = app.buttons["appearance.resetScale"].firstMatch
        XCTAssertTrue(slider.waitForExistence(timeout: 10))
        for (index, name) in names.enumerated() {
            if index != 0 { increase.tap() }
            XCTAssertTrue(app.navigationBars["Appearance"].exists)
            XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5))
            XCTAssertEqual(increase.isEnabled, index < 6)
            XCTAssertEqual(decrease.isEnabled, index > 0)
            XCTAssertEqual(reset.isEnabled, index != 4)
            capture(app, "size-\(index)")
        }
        decrease.tap()
        XCTAssertTrue(app.staticTexts["Large"].waitForExistence(timeout: 5))
        reset.tap()
        XCTAssertTrue(app.staticTexts["Standard"].waitForExistence(timeout: 5))
        // On wide iPad controls, XCTest's approximate normalized adjustment
        // can stop at the next detent. Drag the thumb to each physical end.
        let wide = slider.frame.width > 500
        if wide {
            drag(slider, from: 4.0 / 6.0, to: 0)
        } else {
            slider.adjust(toNormalizedSliderPosition: 0)
        }
        capture(app, "size-drag-minimum")
        XCTAssertTrue(app.staticTexts["Ultra compact"].waitForExistence(timeout: 5))
        if wide {
            drag(slider, from: 0, to: 1)
        } else {
            slider.adjust(toNormalizedSliderPosition: 1)
        }
        capture(app, "size-drag-maximum")
        XCTAssertTrue(app.staticTexts["Largest"].waitForExistence(timeout: 5))
        tapTab(.today, in: app)
        waitForTodayRows(in: app)
        capture(app, "size-largest-today")
        tapTab(.settings, in: app)
        XCTAssertTrue(app.navigationBars["Appearance"].waitForExistence(timeout: 5))
        app.terminate()
        app = launchApp(resetState: false)
        waitForTodayRows(in: app)
        openSettingsPage(AccessibilityID.Settings.appearanceRow, in: app)
        XCTAssertTrue(app.staticTexts["Largest"].waitForExistence(timeout: 5))
        let current = app.buttons[AccessibilityID.Settings.habitThemeRow("glacier")].firstMatch
        scrollTo(current, in: app)
        XCTAssertTrue(current.isSelected)
        capture(app, "size-relaunch-glacier")
    }

    @MainActor private func drag(_ slider: XCUIElement, from start: CGFloat, to end: CGFloat) {
        let width = slider.frame.width
        let inset = slider.frame.height / 2
        let thumbX = inset + start * (width - 2 * inset)
        let source = slider.coordinate(withNormalizedOffset: CGVector(dx: thumbX / width, dy: 0.5))
        let edge = slider.coordinate(withNormalizedOffset: CGVector(dx: end, dy: 0.5))
        source.press(forDuration: 0.3, thenDragTo: edge, withVelocity: .slow, thenHoldForDuration: 0.4)
    }

    @MainActor func testSearchBySynonymAndNavigate() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true)
        tapTab(.settings, in: app)
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("text size")
        let result = app.buttons[AccessibilityID.Settings.appearanceRow].firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["settings.vacation"].waitForNonExistence(timeout: 5))
        capture(app, "search-results")
        result.tap()
        XCTAssertTrue(app.sliders["appearance.interfaceScale"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
    }

    @MainActor func testSearchOmitsPersonalContentAndCanClear() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true)
        tapTab(.settings, in: app)
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Morning meditation")
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.appearanceRow].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["settings.noResults"].firstMatch.waitForExistence(timeout: 5))
        capture(app, "search-empty")
        search.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["settings.vacation"].waitForExistence(timeout: 5))
    }

    @MainActor func testLargestAccessibilityCategory() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true, habitTheme: "bloom",
                            seedTimeSince: true, contentSize: "UICTContentSizeCategoryAccessibilityXXXL")
        waitForTodayRows(in: app)
        capture(app, "access-today")
        tapTab(.settings, in: app)
        let appearance = app.buttons[AccessibilityID.Settings.appearanceRow].firstMatch
        XCTAssertTrue(appearance.waitForExistence(timeout: 10))
        capture(app, "access-settings")
        appearance.tap()
        let increase = app.buttons["appearance.increase"].firstMatch
        scrollTo(increase, in: app)
        capture(app, "access-appearance")
        increase.tap()
        XCTAssertTrue(app.staticTexts["Extra compact"].waitForExistence(timeout: 5))
        let row = app.buttons[AccessibilityID.Settings.habitThemeRow("tide")].firstMatch
        scrollTo(row, in: app)
        row.tap()
        XCTAssertTrue(row.isSelected)
        capture(app, "access-themes")
        tapTab(.overview, in: app)
        let week = app.buttons["overview.weeklyReview"].firstMatch
        scrollTo(week, in: app)
        week.tap()
        XCTAssertTrue(app.buttons["weeklyReview.done"].waitForExistence(timeout: 10))
        capture(app, "access-week")
        app.swipeUp(velocity: .slow)
        capture(app, "access-week-rows")
    }
}
