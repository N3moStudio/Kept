import XCTest

final class SettingsPresentationUITests: KeptUITestCase {
    @MainActor
    func testPauseOneHabitAndResumeIt() {
        let app = launchApp(seedProduction: true, seedForScreenshots: true)
        openSettingsPage("settings.vacation", in: app)
        let selector = app.buttons["plan.pick.0"].firstMatch
        XCTAssertTrue(selector.waitForExistence(timeout: 10))
        selector.tap()
        let next = app.buttons["plan.next"].firstMatch
        scrollTo(next, in: app)
        scrollClearOfTabBar(next, in: app)
        XCTAssertTrue(next.isEnabled)
        next.tap()
        let mode = app.segmentedControls["plan.mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: 10))
        XCTAssertTrue(mode.buttons["Same dates"].isSelected)
        capture(app, "vacation-same-dates")
        let pause = app.buttons["plan.save"].firstMatch
        scrollTo(pause, in: app)
        scrollClearOfTabBar(pause, in: app)
        XCTAssertTrue(pause.isEnabled)
        pause.tap()
        let resume = app.buttons["plan.end.0"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        capture(app, "vacation-one-habit")
        resume.tap()
        XCTAssertTrue(selector.waitForExistence(timeout: 10))
    }

    @MainActor
    func testAboutShowsReleaseVersionAndBuild() throws {
        let app = launchApp()
        openSettingsPage("settings.about", in: app)
        XCTAssertTrue(app.navigationBars["About Kept"].waitForExistence(timeout: 5))

        // All targets share the release numbers. Read the test bundle independently
        // so the expected values follow future builds without hard-coded fixtures.
        let release = Bundle(for: SettingsPresentationUITests.self)
        let fields = [("about.version", "Version", "CFBundleShortVersionString"),
                      ("about.build", "Build", "CFBundleVersion")]
        for (identifier, label, key) in fields {
            let expected = try XCTUnwrap(release.object(forInfoDictionaryKey: key) as? String)
            let row = app.descendants(matching: .any)[identifier].firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            XCTAssertEqual(row.label, label)
            XCTAssertEqual(row.value as? String, expected)
        }
        capture(app, "about-version-and-build")
    }

    @MainActor
    func testCancelingBackupSharePreservesLastExport() {
        let app = launchApp()
        openImportSettings(in: app)

        let export = app.buttons["backup.export"]
        scrollTo(export, in: app)
        let lastExport = app.staticTexts["backup.lastExport"]
        let previousStatus = lastExport.exists ? lastExport.label : nil
        export.tap()
        let json = app.buttons["JSON"]
        XCTAssertTrue(json.waitForExistence(timeout: 5))
        json.tap()

        let close = app.buttons.matching(NSPredicate(format: "label IN %@", ["Close", "Cancel"])).firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 10), app.debugDescription)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        let ready = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: export)
        wait(for: [ready], timeout: 5)
        XCTAssertEqual(lastExport.exists ? lastExport.label : nil, previousStatus)
    }

    @MainActor
    func testAppearanceChoicesPreserveNavigationAndPersist() {
        var app = launchApp(seedProduction: true)
        tapTab(.settings, in: app)
        capture(app, "settings-kit-overview")
        openSettingsPage(AccessibilityID.Settings.appearanceRow, in: app)
        let tide = app.buttons[AccessibilityID.Settings.habitThemeRow("tide")].firstMatch
        scrollTo(tide, in: app)
        tide.tap()
        XCTAssertTrue(tide.isSelected)
        XCTAssertTrue(app.navigationBars["Appearance"].exists)
        capture(app, "settings-tide")
        tapTab(.today, in: app)
        waitForTodayRows(in: app)
        capture(app, "today-tide")
        tapTab(.settings, in: app)
        XCTAssertTrue(app.navigationBars["Appearance"].exists, "Palette changes must keep the navigation stack.")
        XCTAssertTrue(tide.isSelected)
        let iris = app.buttons[AccessibilityID.Settings.habitThemeRow("iris")].firstMatch
        scrollTo(iris, in: app)
        iris.tap()
        XCTAssertFalse(app.buttons["appearance.surface.solid"].exists)
        capture(app, "settings-iris")
        app.terminate()
        app = launchApp(resetState: false)
        openSettingsPage(AccessibilityID.Settings.appearanceRow, in: app)
        let savedIris = app.buttons[AccessibilityID.Settings.habitThemeRow("iris")].firstMatch
        scrollTo(savedIris, in: app)
        XCTAssertTrue(savedIris.isSelected)
        goBack(in: app)
        XCTAssertTrue(app.navigationBars["Settings"].exists)
        openSettingsPage("settings.importExport", in: app)
        XCTAssertTrue(app.buttons["backup.paste"].exists)
        capture(app, "settings-kit-import")
    }

    @MainActor
    func testRetiredPaletteOpensAsKeptWithoutExtraChoices() {
        let app = launchApp(habitTheme: "vivid")
        openSettingsPage(AccessibilityID.Settings.appearanceRow, in: app)
        let kept = app.buttons[AccessibilityID.Settings.habitThemeRow("kado")].firstMatch
        scrollTo(kept, in: app)
        XCTAssertTrue(kept.isSelected)
        XCTAssertFalse(app.buttons[AccessibilityID.Settings.habitThemeRow("vivid")].exists)
        XCTAssertFalse(app.buttons[AccessibilityID.Settings.habitThemeRow("classic")].exists)
    }
}
