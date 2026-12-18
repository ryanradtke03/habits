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

    /// Opens Gym on a temporary store, so the test starts from known data.
    @MainActor
    private func launchGym(seeded: Bool, extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-debug.inMemoryStore", "YES", "-debug.seedSampleData", seeded ? "YES" : "NO"]
        app.launchArguments += extraArguments
        app.launch()
        app.buttons["space-gym"].tap()
        XCTAssertTrue(app.buttons["gym-tab-history"].waitForExistence(timeout: 5))
        app.buttons["gym-tab-history"].tap()
        return app
    }

    @MainActor
    func testNewWorkoutButtonOpensASheetOnBothTabs() throws {
        let app = launchGym(seeded: false)

        for tab in ["gym-tab-history", "gym-tab-library"] {
            app.buttons[tab].tap()
            app.buttons["New workout"].tap()
            let sheet = app.navigationBars["New workout"]
            XCTAssertTrue(sheet.waitForExistence(timeout: 5))
            sheet.buttons["Cancel"].tap()
            XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))
        }
    }

    @MainActor
    private func swipeDown(_ sheet: XCUIElement, in app: XCUIApplication) {
        let bar = sheet.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        bar.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
    }

    @MainActor
    func testSheetsCloseWithASwipeDown() throws {
        let app = launchGym(seeded: false)
        app.buttons["New workout"].tap()
        let sheet = app.navigationBars["New workout"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))

        swipeDown(sheet, in: app)
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))
    }

    /// No Gym sheet holds edits yet, so this uses the example in the design catalog.
    @MainActor
    func testClosingASheetWithChangesAsksFirst() throws {
        let app = XCUIApplication()
        app.launch()
        app.buttons["Debug menu"].tap()
        app.buttons["Design catalog"].tap()
        let open = app.buttons["Open a sheet"]
        for _ in 0..<15 where !open.isHittable { app.swipeUp(velocity: .fast) }
        let sheet = app.navigationBars["Example sheet"]
        let discard = app.buttons["Discard changes"]

        // Unchanged: Cancel closes it without asking.
        open.tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        sheet.buttons["Cancel"].tap()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))

        // Changed: a swipe down asks, and tapping away keeps the sheet open.
        open.tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        app.switches["Unsaved change"].firstMatch.tap()
        swipeDown(sheet, in: app)
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)).tap()
        XCTAssertTrue(discard.waitForNonExistence(timeout: 5))
        XCTAssertTrue(sheet.exists)

        // Changed: Cancel asks too, and discarding closes it.
        sheet.buttons["Cancel"].tap()
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testEmptyStatesOfferTheirActions() throws {
        let app = launchGym(seeded: false)

        XCTAssertTrue(app.staticTexts.matching(labelContaining: "No workouts yet").firstMatch.exists)
        app.buttons["Start a workout"].tap()
        let newWorkout = app.navigationBars["New workout"]
        XCTAssertTrue(newWorkout.waitForExistence(timeout: 5))
        newWorkout.buttons["Cancel"].tap()
        XCTAssertTrue(newWorkout.waitForNonExistence(timeout: 5))

        app.buttons["gym-tab-library"].tap()
        XCTAssertTrue(
            app.staticTexts.matching(labelContaining: "No templates yet").firstMatch.waitForExistence(timeout: 5))
        app.buttons["Create template"].tap()
        XCTAssertTrue(app.navigationBars["Create template"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testInProgressCardResumesAndDisappearsOnceFinished() throws {
        let app = launchGym(seeded: true)

        let resume = app.buttons["Resume"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(labelContaining: "2 sets").firstMatch.exists)
        resume.tap()
        let session = app.navigationBars["CHEST and TRI"]
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        session.buttons.firstMatch.tap()
        XCTAssertTrue(resume.waitForExistence(timeout: 5))

        app.buttons["New workout"].tap()
        XCTAssertTrue(app.buttons["Finish workout"].waitForExistence(timeout: 5))
        app.buttons["Finish workout"].tap()
        let sheet = app.navigationBars["New workout"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        sheet.buttons["Cancel"].tap()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))
        XCTAssertFalse(resume.exists)
    }

    @MainActor
    func testHistoryRowOpensItsWorkout() throws {
        let app = launchGym(seeded: true)

        let row = app.buttons.matching(labelContaining: "BACK and BI, ").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.navigationBars["BACK and BI"].waitForExistence(timeout: 5))

        for text in [
            "Date, ", "Started, ", "Duration, ", "Pull-up", "Goal 4 × 8 · BW", "4 of 4 sets",
            "Set 1, 8 reps, bodyweight",
        ] {
            let element = app.descendants(matching: .any).matching(labelContaining: text).firstMatch
            XCTAssertTrue(element.exists, text)
        }
    }

    /// Drags from the left edge of the screen, like the system back gesture.
    @MainActor
    private func swipeBackFromEdge(_ app: XCUIApplication) {
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
        let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: middle)
    }

    @MainActor
    func testEveryPushedScreenHasABackButtonAndAnEdgeSwipe() throws {
        let app = launchGym(seeded: true)
        let gym = app.navigationBars["Gym"]
        let session = app.navigationBars["CHEST and TRI"]

        app.buttons["Resume"].tap()
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        let back = session.buttons.firstMatch
        XCTAssertFalse(back.label.isEmpty)
        XCTAssertLessThan(back.frame.midX, app.frame.width / 4)
        XCTAssertGreaterThanOrEqual(back.frame.width.rounded(), 44)
        XCTAssertGreaterThanOrEqual(back.frame.height.rounded(), 44)
        back.tap()
        XCTAssertTrue(gym.waitForExistence(timeout: 5))

        app.buttons["Resume"].tap()
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        swipeBackFromEdge(app)
        XCTAssertTrue(gym.waitForExistence(timeout: 5))

        swipeBackFromEdge(app)
        XCTAssertTrue(app.navigationBars["Habits"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testGoingBackKeepsTheScrollPosition() throws {
        let app = launchGym(seeded: true, extraArguments: ["-debug.sampleSessionCount", "250"])

        let history = app.descendants(matching: .any)["gym-history"].firstMatch
        for _ in 0..<3 { history.swipeUp() }
        let rows = app.buttons.matching(labelContaining: "LEGS, ").allElementsBoundByIndex
        let row = try XCTUnwrap(rows.first { $0.isHittable })
        let label = row.label
        let position = row.frame.minY

        row.tap()
        XCTAssertTrue(app.navigationBars["LEGS"].waitForExistence(timeout: 5))
        app.navigationBars["LEGS"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Gym"].waitForExistence(timeout: 5))

        let sameRow = app.buttons[label]
        XCTAssertTrue(sameRow.isHittable)
        XCTAssertEqual(sameRow.frame.minY, position, accuracy: 2)
    }

    @MainActor
    func testGoingBackKeepsTheSelectedTab() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()

        app.open(URL(string: "habits://gym/session/5A3B1E00-0000-4000-8000-0000000000A1")!)
        let session = app.navigationBars["CHEST and TRI"]
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        session.buttons.firstMatch.tap()

        XCTAssertTrue(app.navigationBars["Gym"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["gym-tab-library"].isSelected)
        app.buttons["gym-tab-history"].tap()
    }

    @MainActor
    func testSampleDataHidesTheEmptyStates() throws {
        let app = launchGym(seeded: true)

        XCTAssertFalse(app.buttons["Start a workout"].exists)
        app.buttons["gym-tab-library"].tap()
        XCTAssertFalse(app.buttons["Create template"].exists)
    }

    @MainActor
    func testNewWorkoutAsksToResumeOrFinishTheCurrentOne() throws {
        let app = launchGym(seeded: true)

        app.buttons["New workout"].tap()
        XCTAssertTrue(app.buttons["Resume workout"].waitForExistence(timeout: 5))
        app.buttons["Resume workout"].tap()
        let session = app.navigationBars["CHEST and TRI"]
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        session.buttons.firstMatch.tap()

        XCTAssertTrue(app.buttons["New workout"].waitForExistence(timeout: 5))
        app.buttons["New workout"].tap()
        XCTAssertTrue(app.buttons["Finish workout"].waitForExistence(timeout: 5))
        app.buttons["Finish workout"].tap()
        XCTAssertTrue(app.navigationBars["New workout"].waitForExistence(timeout: 5))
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

        let notFound = app.staticTexts.matching(labelContaining: "Workout not found").firstMatch
        XCTAssertTrue(notFound.waitForExistence(timeout: 5))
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

extension XCUIElementQuery {
    /// Elements whose label contains `text`, for views that merge several texts into one element.
    fileprivate func matching(labelContaining text: String) -> XCUIElementQuery {
        matching(NSPredicate(format: "label CONTAINS %@", text))
    }
}
