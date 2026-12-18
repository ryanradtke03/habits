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
}
