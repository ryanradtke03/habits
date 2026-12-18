import XCTest

/// Placeholder so the UI test target has one passing test: the app launches and shows its title.
final class HabitsUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAppLaunches() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Habits"].waitForExistence(timeout: 5))
    }
}
