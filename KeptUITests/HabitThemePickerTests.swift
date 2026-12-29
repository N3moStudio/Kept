import XCTest
import UIKit

/// Exercises the unified themes and Display controls.
final class HabitThemePickerTests: KeptUITestCase {

    private func themeRow(_ rawValue: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons[AccessibilityID.Settings.habitThemeRow(rawValue)].firstMatch
    }

    /// Settings → Appearance, where the picker lives.
    @MainActor
    private func openAppearance(in app: XCUIApplication) {
        tapTab(.settings, in: app)
        let row = app.descendants(matching: .any)[AccessibilityID.Settings.appearanceRow].firstMatch
        scrollTo(row, in: app)
        capture(app, "settings-appearance-row")
        row.tap()
        XCTAssertFalse(app.buttons["appearance.surface.solid"].exists)
        XCTAssertFalse(app.buttons["appearance.surface.liquidGlass"].exists)
        XCTAssertFalse(app.staticTexts["Liquid Glass"].exists)
    }

    @MainActor
    private func assertDarkCardLayout(in app: XCUIApplication) {
        let layout = app.buttons["today.layout"].firstMatch
        XCTAssertTrue(layout.waitForExistence(timeout: 15))
        if let value = layout.value as? String, !value.isEmpty {
            XCTAssertEqual(value, "Cards")
        }
        // iOS can expose an empty value for a toolbar Menu. Check the
        // real layout too: only compact dark cards put the grips behind
        // a Reorder habits command instead of displaying them inline.
        XCTAssertFalse(elements(withIdentifierPrefix: "reorder.habit.", in: app).firstMatch.exists)
        layout.tap()
        let reorder = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "Reorder habits")).firstMatch
        XCTAssertTrue(reorder.waitForExistence(timeout: 15), "Dark card controls are missing.")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.88, dy: 0.77)).tap()
        XCTAssertTrue(reorder.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testDefaultDarkCardsAndThemePersist() {
        var app = launchApp(seedProduction: true, seedForScreenshots: true)
        waitForTodayRows(in: app)
        capture(app, "dark-cards-today")
        assertDarkCardLayout(in: app)
        app.terminate()
        app = launchApp(resetState: false)
        waitForTodayRows(in: app)
        capture(app, "dark-cards-relaunch")
        assertDarkCardLayout(in: app)
        openAppearance(in: app)
        let display = app.segmentedControls["appearance.display"]
        XCTAssertTrue(display.waitForExistence(timeout: 10))
        XCTAssertTrue(display.buttons["Dark"].isSelected)
        XCTAssertFalse(app.buttons["appearance.darkCards"].exists)
        capture(app, "dark-cards-settings")
        display.buttons["Light"].tap()
        XCTAssertTrue(display.buttons["Light"].isSelected)
    }

    @MainActor
    func testShadingIsBuiltInAcrossDisplayModes() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true)
        openAppearance(in: app)
        let display = app.segmentedControls["appearance.display"]
        XCTAssertTrue(display.waitForExistence(timeout: 10))
        for mode in ["Light", "Dark"] {
            display.buttons[mode].tap()
            XCTAssertFalse(app.switches["appearance.progressiveShading"].exists)
            XCTAssertFalse(app.buttons["appearance.darkCards"].exists)
            tapTab(.today, in: app)
            waitForTodayRows(in: app)
            capture(app, "shading-" + mode)
            tapTab(.settings, in: app)
        }
    }

    @MainActor
    func testChoosingTideRecoloursTheAppWithoutARelaunch() throws {
        let app = launchApp(seedProduction: true, seedForScreenshots: true)
        waitForTodayRows(in: app)
        let rowID = todayRows(in: app).firstMatch.identifier
        let row = app.descendants(matching: .any)[rowID].firstMatch
        let before = try badgePixels(for: row)

        openAppearance(in: app)
        let kept = themeRow("kado", in: app)
        let tide = themeRow("tide", in: app)
        scrollTo(tide, in: app)
        XCTAssertTrue(kept.isSelected, "Kept should be the theme a fresh install starts on.")

        tide.tap()
        let selected = expectation(for: NSPredicate(format: "isSelected == true"), evaluatedWith: tide)
        wait(for: [selected], timeout: 5)
        XCTAssertFalse(kept.isSelected, "Choosing Tide should deselect Kept.")

        tapTab(.overview, in: app)
        XCTAssertTrue(app.navigationBars["Overview"].waitForExistence(timeout: 10),
                      "Overview should open after changing habit colors.")
        tapTab(.today, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        let after = try badgePixels(for: row)
        XCTAssertNotEqual(before, after, "The habit's painted badge must change in the running app.")
    }

    @MainActor
    private func badgePixels(for row: XCUIElement) throws -> Data {
        let image = row.screenshot().image
        let pixels = try XCTUnwrap(image.cgImage)
        // Only the leading badge: excludes text, counts, clocks and controls.
        let crop = CGRect(x: 0, y: 4 * image.scale, width: 38 * image.scale, height: 38 * image.scale)
        let badge = try XCTUnwrap(pixels.cropping(to: crop))
        let data = try XCTUnwrap(UIImage(cgImage: badge).pngData())
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = "habit-badge"
        attachment.lifetime = .keepAlways
        add(attachment)
        return data
    }

    @MainActor
    func testAppearanceAndPaletteSurviveRelaunch() {
        var app = launchApp(seedProduction: true, seedForScreenshots: true)
        openAppearance(in: app)
        let display = app.segmentedControls["appearance.display"]
        XCTAssertTrue(display.waitForExistence(timeout: 5))
        display.buttons["Light"].tap()
        let light = pagePixel(in: app)
        display.buttons["Dark"].tap()
        let dark = pagePixel(in: app)
        XCTAssertNotEqual(light, dark, "The page itself must change when Display changes.")
        let ember = themeRow("ember", in: app)
        scrollTo(ember, in: app)
        ember.tap()
        XCTAssertTrue(ember.isSelected)
        capture(app, "appearance-dark-ember")
        app.terminate()
        app = launchApp(resetState: false)
        openAppearance(in: app)
        XCTAssertTrue(app.segmentedControls["appearance.display"].buttons["Dark"].isSelected)
        XCTAssertTrue(themeRow("ember", in: app).isSelected)
        XCTAssertNotEqual(dark, pagePixel(in: app), "Ember changes the page color as well as the habit swatches.")
        app.segmentedControls["appearance.display"].buttons["Light"].tap()
        capture(app, "appearance-light-ember")
        app.segmentedControls["appearance.display"].buttons["System"].tap()
        XCTAssertTrue(app.segmentedControls["appearance.display"].buttons["System"].isSelected)
    }

    @MainActor
    private func pagePixel(in app: XCUIApplication) -> Data? {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let image = app.screenshot().image
        guard let cg = image.cgImage,
              let pixel = cg.cropping(to: CGRect(x: image.scale * 4, y: CGFloat(cg.height) / 2, width: 1, height: 1))
        else { return nil }
        return pixel.dataProvider?.data as Data?
    }

    /// Every app palette should be selectable and repaint the visible page.
    @MainActor
    func testEveryPaletteIsSelectableInPersonalEdition() {
        checkEveryPalette(display: "Dark", prefix: "palette")
    }

    @MainActor
    func testEveryPaletteInLightAppearance() {
        checkEveryPalette(display: "Light", prefix: "sunlit")
    }

    @MainActor
    private func checkEveryPalette(display: String, prefix: String) {
        executionTimeAllowance = 1200
        let app = launchApp(seedProduction: true, seedForScreenshots: true)
        openAppearance(in: app)
        let modes = app.segmentedControls["appearance.display"]
        XCTAssertTrue(modes.waitForExistence(timeout: 8))
        modes.buttons[display].tap()
        XCTAssertTrue(modes.buttons[display].isSelected)
        var paintedPages = Set<Data>()
        let themes = ["kado", "tide", "iris", "ember",
                      "porcelain", "sand", "glacier", "afterhours", "ion", "copper", "bloom", "blueprint", "titanium"]
        for theme in themes {
            let row = themeRow(theme, in: app)
            scrollTo(row, in: app)
            scrollClearOfTabBar(row, in: app)
            XCTAssertTrue(row.isHittable)
            row.tap()
            // One tap must update the selection, the painted page and the
            // retained destination when we come back from another tab.
            let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: row)
            let result = XCTWaiter.wait(for: [selected], timeout: 8)
            if result != .completed { capture(app, "\(prefix)-failure-\(theme)") }
            XCTAssertEqual(result, .completed, "Selection did not move to \(theme)")
            XCTAssertTrue(row.isSelected)
            let pixels = pagePixel(in: app)
            XCTAssertNotNil(pixels)
            if let pixels { paintedPages.insert(pixels) }
            capture(app, "\(prefix)-page-\(theme)")
            tapTab(.overview, in: app)
            XCTAssertTrue(app.navigationBars["Overview"].waitForExistence(timeout: 10))
            capture(app, "\(prefix)-overview-\(theme)")
            tapTab(.settings, in: app)
            XCTAssertTrue(app.navigationBars["Appearance"].waitForExistence(timeout: 10))
            XCTAssertTrue(row.isSelected, "Selection lost on return for \(theme)")
        }
        XCTAssertEqual(paintedPages.count, themes.count, "Every palette must visibly recolor the page.")
        XCTAssertFalse(themeRow("classic", in: app).exists)
        XCTAssertFalse(themeRow("vivid", in: app).exists)
        XCTAssertFalse(app.buttons["appearance.surface.solid"].exists)
        capture(app, "habit-theme-all-palettes-available")
    }
}

/// Photographs the alternate palettes for the PR record: Today,
/// Overview and the medium widget, in whichever appearance the
/// simulator is in — `simctl ui <udid> appearance dark` between two
/// runs gives both. Asserts only that each screen was reached, so
/// `make e2e` skips it, as it does `ScreenshotTests`.
final class HabitPaletteCaptureTests: KeptUITestCase {

    private let alternateThemes = ["tide", "ember", "iris"]

    @MainActor
    func testCaptureEveryPaidPalette() {
        for theme in alternateThemes {
            let app = launchApp(
                seedProduction: true, seedForScreenshots: true,
                supporter: true, habitTheme: theme
            )
            waitForTodayRows(in: app)
            capture(app, "palette-\(theme)-today")
            tapTab(.overview, in: app)
            Thread.sleep(forTimeInterval: 1.0)
            capture(app, "palette-\(theme)-overview")
            app.terminate()

            let gallery = launchApp(
                seedProduction: true, seedForScreenshots: true, widgetGallery: true,
                supporter: true, habitTheme: theme
            )
            let medium = gallery.otherElements[AccessibilityID.Screenshot.widgetMedium]
            XCTAssertTrue(medium.waitForExistence(timeout: 30), "No widget gallery for \(theme).")
            Thread.sleep(forTimeInterval: 1.0)
            let attachment = XCTAttachment(screenshot: medium.screenshot())
            attachment.name = "palette-\(theme)-widget"
            attachment.lifetime = .keepAlways
            add(attachment)
            gallery.terminate()
        }
    }
}
