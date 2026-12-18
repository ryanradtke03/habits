import XCTest

final class HabitsUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAppLaunchesToHome() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Habits"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testHomeShowsACardPerSpaceAndOnlyGymIsTappable() throws {
        let app = XCUIApplication()
        app.launch()

        let gym = app.buttons["space-gym"]
        let food = app.buttons["space-food"]
        let daily = app.buttons["space-daily"]
        XCTAssertTrue(gym.waitForExistence(timeout: 5))
        XCTAssertTrue(food.exists)
        XCTAssertTrue(daily.exists)

        XCTAssertTrue(gym.isEnabled)
        XCTAssertFalse(food.isEnabled)
        XCTAssertFalse(daily.isEnabled)
    }

    @MainActor
    func testTappingGymPushesItsRootAndBackReturnsHome() throws {
        let app = XCUIApplication()
        app.launch()

        app.buttons["space-gym"].tap()
        let gymBar = app.navigationBars["Gym"]
        XCTAssertTrue(gymBar.waitForExistence(timeout: 5))

        gymBar.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Habits"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testGymTabsSwitchAndAreRememberedAfterLeavingAndRelaunching() throws {
        let app = XCUIApplication()
        app.launch()
        app.buttons["space-gym"].tap()

        let history = app.buttons["gym-tab-history"]
        let library = app.buttons["gym-tab-library"]
        XCTAssertTrue(history.waitForExistence(timeout: 5))

        // An earlier run may have left either tab selected, so start from a known one.
        history.tap()
        XCTAssertTrue(history.isSelected)
        XCTAssertFalse(library.isSelected)

        library.tap()
        XCTAssertTrue(library.isSelected)
        XCTAssertFalse(history.isSelected)

        app.navigationBars["Gym"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Habits"].waitForExistence(timeout: 5))
        app.buttons["space-gym"].tap()
        XCTAssertTrue(library.waitForExistence(timeout: 5))
        XCTAssertTrue(library.isSelected)

        app.terminate()
        app.launch()
        app.buttons["space-gym"].tap()
        XCTAssertTrue(library.waitForExistence(timeout: 5))
        XCTAssertTrue(library.isSelected)
        history.tap()
    }

    /// Seeds sample data (only into an empty store) and opens the in-progress session by link.
    @MainActor
    func testSessionDeepLinkOpensThatSession() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-debug.seedSampleData", "YES"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Habits"].waitForExistence(timeout: 5))

        app.open(URL(string: "habits://gym/session/5A3B1E00-0000-4000-8000-0000000000A1")!)

        XCTAssertTrue(app.navigationBars["CHEST and TRI"].waitForExistence(timeout: 5))
        // LabeledContent merges "Status" and its value into one accessibility element.
        let status = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'In progress'"))
        XCTAssertTrue(status.firstMatch.exists)
    }

    @MainActor
    func testUnknownSessionLinkShowsNotFound() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Habits"].waitForExistence(timeout: 5))

        app.open(URL(string: "habits://gym/session/00000000-0000-4000-8000-000000000000")!)

        XCTAssertTrue(app.staticTexts["Workout not found"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testMalformedLinkLeavesTheAppOnHome() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Habits"].waitForExistence(timeout: 5))

        app.open(URL(string: "habits://gym/session/not-a-uuid")!)

        XCTAssertTrue(app.navigationBars["Habits"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["Gym"].exists)
    }
}
