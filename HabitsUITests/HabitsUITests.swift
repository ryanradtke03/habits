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
        app.launchArguments += ["-debug.disableAnimations", "YES", "-debug.resetSettings", "YES"]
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
        assertTemplateEditorIsReady(app)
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
            "Date, ", "Time, ", "Duration, ", "Pull-up", "Goal 4 × 8 · BW", "4 of 4 sets",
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
        try checkGoingBackKeepsTheScrollPosition(in: app)
    }

    /// The same when the app opened on Library, as it does if that was the last tab used.
    @MainActor
    func testGoingBackKeepsTheScrollPositionAfterOpeningOnLibrary() throws {
        let app = launchGym(seeded: true, extraArguments: ["-debug.sampleSessionCount", "250"])
        app.buttons["gym-tab-library"].tap()
        XCTAssertTrue(app.buttons["gym-tab-library"].isSelected)
        app.navigationBars["Gym"].buttons.firstMatch.tap()
        app.buttons["space-gym"].tap()
        XCTAssertTrue(app.buttons["gym-tab-library"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["gym-tab-library"].isSelected)
        app.buttons["gym-tab-history"].tap()
        try checkGoingBackKeepsTheScrollPosition(in: app)
    }

    @MainActor
    func testTheLargeTitleShrinksOnTheTabOpenedSecond() throws {
        // Text this large makes the Library long enough to scroll.
        let app = launchGym(
            seeded: true,
            extraArguments: [
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
            ])
        let bar = app.navigationBars["Gym"]
        for tab in ["library", "history"] {
            app.buttons["gym-tab-\(tab)"].tap()
            XCTAssertTrue(app.buttons["gym-tab-\(tab)"].isSelected)
            let height = bar.frame.height
            let list = app.descendants(matching: .any)["gym-\(tab)"].firstMatch
            list.swipeUp()
            XCTAssertLessThan(bar.frame.height, height, tab)
            list.swipeDown()
            list.swipeDown()
            XCTAssertEqual(bar.frame.height, height, accuracy: 1, tab)
        }
    }

    @MainActor
    private func checkGoingBackKeepsTheScrollPosition(in app: XCUIApplication) throws {
        let history = app.descendants(matching: .any)["gym-history"].firstMatch
        for _ in 0..<3 { history.swipeUp() }
        let rows = app.buttons.matching(labelContaining: "LEGS, ").allElementsBoundByIndex
        // In the middle of the screen, clear of the status bar and the tab bar.
        let middle = (app.frame.height * 0.25)...(app.frame.height * 0.75)
        let row = try XCTUnwrap(rows.first { middle.contains($0.frame.midY) })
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
    private func element(_ app: XCUIApplication, labelContaining text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(labelContaining: text).firstMatch
    }

    /// Opens the newest finished sample workout in edit mode. Its first exercise is Pull-up, 4 × 8.
    @MainActor
    private func editFirstWorkout(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(labelContaining: "BACK and BI, ").firstMatch.tap()
        let bar = app.navigationBars["BACK and BI"]
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        bar.buttons["Edit"].tap()
        XCTAssertTrue(bar.buttons["Done"].waitForExistence(timeout: 5))
        return bar
    }

    /// Taps + on the first set's reps stepper, which is one adjustable element for VoiceOver.
    @MainActor
    private func addARepToTheFirstSet(_ app: XCUIApplication) {
        let stepper = app.descendants(matching: .any)["Set 1 reps"].firstMatch
        XCTAssertTrue(stepper.waitForExistence(timeout: 5))
        stepper.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).tap()
    }

    @MainActor
    func testEditingAPastWorkoutSavesWithDone() throws {
        let app = launchGym(seeded: true)
        let bar = editFirstWorkout(app)

        // Sets first: the keyboard covers them once the note is being typed.
        addARepToTheFirstSet(app)
        app.buttons["Delete set 2"].firstMatch.tap()
        let note = app.textFields["Workout note"].firstMatch
        note.tap()
        note.typeText("Slept badly")
        bar.buttons["Done"].tap()

        XCTAssertTrue(bar.buttons["Edit"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Slept badly").exists)
        XCTAssertTrue(element(app, labelContaining: "3 of 4 sets").exists)
        XCTAssertTrue(element(app, labelContaining: "Set 1, 9 reps, bodyweight").exists)
    }

    @MainActor
    func testCancellingAnEditDiscardsItAfterAsking() throws {
        let app = launchGym(seeded: true)
        let bar = editFirstWorkout(app)

        // Nothing changed: Cancel leaves edit mode right away.
        bar.buttons["Cancel"].tap()
        XCTAssertTrue(bar.buttons["Edit"].waitForExistence(timeout: 5))

        bar.buttons["Edit"].tap()
        addARepToTheFirstSet(app)
        // The back swipe must not throw the edit away.
        swipeBackFromEdge(app)
        XCTAssertTrue(bar.buttons["Done"].exists)
        bar.buttons["Cancel"].tap()
        let discard = app.buttons["Discard changes"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()

        XCTAssertTrue(bar.buttons["Edit"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Set 1, 8 reps, bodyweight").exists)
        XCTAssertTrue(element(app, labelContaining: "4 of 4 sets").exists)
    }

    /// Rows grow in edit mode, so the same exercise must be brought back to the top.
    @MainActor
    func testSwitchingToEditModeKeepsThePlace() throws {
        let app = launchGym(seeded: true)
        app.buttons.matching(labelContaining: "BACK and BI, ").firstMatch.tap()
        let bar = app.navigationBars["BACK and BI"]
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        // Drag the third exercise to just under the bar, and let go without a fling.
        let exercise = app.staticTexts["Lat Pulldown"]
        let below = bar.frame.maxY + 40
        for _ in 0..<6 where exercise.frame.midY > below + 20 {
            let distance = min(exercise.frame.midY - below, app.frame.height * 0.5)
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.8))
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -distance)), withVelocity: .slow,
                thenHoldForDuration: 0.3)
        }
        XCTAssertEqual(exercise.frame.midY, below, accuracy: 40)

        for button in ["Edit", "Cancel"] {
            bar.buttons[button].tap()
            XCTAssertTrue(bar.buttons[button].waitForNonExistence(timeout: 5))
            // Measured from the bar as it is now: its large title has collapsed.
            let distance = exercise.frame.midY - bar.frame.maxY
            XCTAssertTrue((0...60).contains(distance), "\(distance) pt below the bar after \(button)")
        }
    }

    @MainActor
    func testAWorkoutInProgressHasNoEditButton() throws {
        let app = launchGym(seeded: true)
        app.buttons["Resume"].tap()
        let bar = app.navigationBars["CHEST and TRI"]
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        XCTAssertFalse(bar.buttons["Edit"].exists)
    }

    @MainActor
    func testSwipingAHistoryRowDeletesItAfterConfirming() throws {
        let app = launchGym(seeded: true)
        let rows = app.buttons.matching(labelContaining: "BACK and BI, ")
        let label = rows.firstMatch.label
        let row = app.buttons[label]
        let confirm = app.buttons["Delete workout"]

        // Tapping away from the question keeps the workout.
        row.swipeLeft()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5))
        XCTAssertTrue(row.exists)

        row.swipeLeft()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testSampleDataHidesTheEmptyStates() throws {
        let app = launchGym(seeded: true)

        XCTAssertFalse(app.buttons["Start a workout"].exists)
        app.buttons["gym-tab-library"].tap()
        XCTAssertTrue(app.buttons["Create template"].waitForExistence(timeout: 5))
        XCTAssertFalse(element(app, labelContaining: "No templates yet").exists)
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

    // MARK: - Search

    @MainActor
    private func search(_ app: XCUIApplication, for text: String) -> XCUIElement {
        app.buttons["Search"].firstMatch.tap()
        let field = app.descendants(matching: .any)["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText(text)
        return field
    }

    @MainActor
    private func cancelSearch(_ app: XCUIApplication) {
        app.buttons["Cancel search"].tap()
        XCTAssertTrue(app.buttons["Cancel search"].waitForNonExistence(timeout: 5))
    }

    /// The first button with this label that can be tapped. While search results cover the History
    /// list, UI tests still see its rows, although they are hidden from VoiceOver.
    @MainActor
    private func tappable(_ app: XCUIApplication, labelContaining text: String) -> XCUIElement? {
        app.buttons.matching(labelContaining: text).allElementsBoundByIndex.first { $0.isHittable }
    }

    @MainActor
    private func waitUntil(_ condition: @escaping @MainActor () -> Bool) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in MainActor.assumeIsolated { condition() } }, object: nil)
        return XCTWaiter.wait(for: [expectation], timeout: 10) == .completed
    }

    @MainActor
    func testSearchingHistoryFindsTitlesAndExercises() throws {
        let app = launchGym(seeded: true)
        let back = "BACK and BI, "
        XCTAssertTrue(waitUntil { self.tappable(app, labelContaining: back) != nil })
        let titleHeight = app.navigationBars["Gym"].frame.height

        // Chest day has an incline dumbbell bench press.
        let field = search(app, for: "INCLINE")
        XCTAssertTrue(waitUntil { self.tappable(app, labelContaining: back) == nil })
        XCTAssertNotNil(tappable(app, labelContaining: "CHEST and TRI, "))
        XCTAssertNotNil(tappable(app, labelContaining: "Resume"))

        app.buttons["Clear search"].tap()
        XCTAssertTrue(waitUntil { self.tappable(app, labelContaining: back) != nil })
        // The list is at the top again after Cancel, with its large title.
        cancelSearch(app)
        XCTAssertTrue(waitUntil { abs(app.navigationBars["Gym"].frame.height - titleHeight) <= 2 })

        _ = search(app, for: "leg")
        XCTAssertTrue(waitUntil { self.tappable(app, labelContaining: back) == nil })
        try XCTUnwrap(tappable(app, labelContaining: "LEGS, ")).tap()
        let session = app.navigationBars["LEGS"]
        XCTAssertTrue(session.waitForExistence(timeout: 5))

        // Back returns to the same results, and the search can still be cancelled.
        session.buttons.firstMatch.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, "leg")
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        // Typing again moves the field up with the keyboard.
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        XCTAssertLessThanOrEqual(field.frame.maxY, app.keyboards.firstMatch.frame.minY)
        XCTAssertNil(tappable(app, labelContaining: back))
        cancelSearch(app)
        XCTAssertTrue(waitUntil { self.tappable(app, labelContaining: back) != nil })
        // Known: after opening a result, iOS keeps the title small until the list is next pulled down.
    }

    @MainActor
    func testSearchWithoutAMatchSaysSoAndCancelRestoresThePlace() throws {
        let app = launchGym(seeded: true, extraArguments: ["-debug.sampleSessionCount", "250"])
        let history = app.descendants(matching: .any)["gym-history"].firstMatch
        for _ in 0..<2 { history.swipeUp() }
        let rows = app.buttons.matching(labelContaining: "LEGS, ").allElementsBoundByIndex
        let middle = (app.frame.height * 0.25)...(app.frame.height * 0.75)
        let row = app.buttons[try XCTUnwrap(rows.first { middle.contains($0.frame.midY) }).label]
        let position = row.frame.minY

        _ = search(app, for: "zumba")
        XCTAssertTrue(element(app, labelContaining: "No results for ‘zumba’").waitForExistence(timeout: 5))
        XCTAssertFalse(row.isHittable)

        cancelSearch(app)
        XCTAssertTrue(waitUntil { row.isHittable })
        XCTAssertEqual(row.frame.minY, position, accuracy: 2)
        XCTAssertTrue(app.buttons["gym-tab-history"].exists)
    }

    @MainActor
    func testSearchingTheLibraryFindsTitlesAndExercises() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        let legs = app.buttons["LEGS"]
        let shoulders = app.buttons["SHOULDERS"]
        XCTAssertTrue(legs.waitForExistence(timeout: 5))

        _ = search(app, for: "squat")
        XCTAssertTrue(shoulders.waitForNonExistence(timeout: 5))
        XCTAssertTrue(legs.exists)

        cancelSearch(app)
        XCTAssertTrue(shoulders.waitForExistence(timeout: 5))
        app.buttons["gym-tab-history"].tap()
    }

    // MARK: - Starting a workout

    @MainActor
    func testStartingAWorkoutFromATemplate() throws {
        let app = launchGym(seeded: true)
        app.buttons["New workout"].tap()
        XCTAssertTrue(app.buttons["Finish workout"].waitForExistence(timeout: 5))
        app.buttons["Finish workout"].tap()
        let sheet = app.navigationBars["New workout"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Create new template"].exists)

        // Finishing today's chest workout made its template the last one used.
        let templates = app.buttons.matching(labelContaining: "Last used").allElementsBoundByIndex
        XCTAssertEqual(templates.count, 4)
        XCTAssertTrue(templates[0].label.hasPrefix("CHEST and TRI, 2 groups · 5 exercises"), templates[0].label)

        app.buttons.matching(labelContaining: "LEGS, 2 groups · 4 exercises").firstMatch.tap()
        let session = app.navigationBars["LEGS"]
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        XCTAssertFalse(sheet.exists)
        XCTAssertTrue(element(app, labelContaining: "Squat").exists)
        XCTAssertTrue(element(app, labelContaining: "0 of 5 sets").exists)

        session.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Resume"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "In progress, LEGS").exists)
        XCTAssertTrue(element(app, labelContaining: "0 sets").exists)
    }

    @MainActor
    func testCreateNewTemplateInThePickerOpensTheEditor() throws {
        let app = launchGym(seeded: false)
        app.buttons["New workout"].tap()
        let create = app.buttons["Create new template"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Save a workout plan once").exists)
        XCTAssertFalse(app.staticTexts["Start from a template"].exists)

        create.tap()
        assertTemplateEditorIsReady(app)
        XCTAssertFalse(app.navigationBars["New workout"].exists)
    }

    /// Opens the editor from the picker and saves a template with one bodyweight exercise.
    @MainActor
    private func createTemplateFromPicker(_ app: XCUIApplication, title: String) {
        let create = app.buttons["Create new template"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        create.tap()
        assertTemplateEditorIsReady(app)
        app.typeText(title)
        app.buttons["Add Group"].tap()
        XCTAssertTrue(
            waitUntil { app.textFields["group-1-title"].value(forKey: "hasKeyboardFocus") as? Bool == true })
        app.typeText("TRI")
        app.buttons["Add Exercise"].tap()
        XCTAssertTrue(app.buttons["Dips"].waitForExistence(timeout: 5))
        app.buttons["Dips"].tap()
        let dips = app.buttons["Dips, 3 × 10, no weight yet"]
        XCTAssertTrue(dips.waitForExistence(timeout: 5))
        dips.tap()
        let goal = app.navigationBars["Goal"]
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        app.switches["Bodyweight (BW)"].switches.firstMatch.tap()
        goal.buttons["Done"].tap()
        XCTAssertTrue(goal.waitForNonExistence(timeout: 5))
        app.navigationBars["Create template"].buttons["Save"].tap()
    }

    @MainActor
    func testSavingATemplateFromThePickerOffersToStartIt() throws {
        let app = launchGym(seeded: true)
        app.buttons["New workout"].tap()
        XCTAssertTrue(app.buttons["Finish workout"].waitForExistence(timeout: 5))
        app.buttons["Finish workout"].tap()
        let question = app.alerts["Start this workout now?"]

        // Not now: the Library, with the new template first and no workout started.
        createTemplateFromPicker(app, title: "ARMS")
        XCTAssertTrue(question.waitForExistence(timeout: 5))
        XCTAssertTrue(question.staticTexts["ARMS is saved in your Library."].exists)
        question.buttons["Not now"].tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["gym-tab-library"].isSelected)
        let arms = element(app, labelContaining: "ARMS")
        XCTAssertTrue(arms.isHittable)
        XCTAssertLessThan(arms.frame.minY, element(app, labelContaining: "LEGS").frame.minY)

        // Start: straight into the workout. The picker opening shows that none was in progress.
        app.buttons["New workout"].tap()
        createTemplateFromPicker(app, title: "DIPS DAY")
        XCTAssertTrue(question.waitForExistence(timeout: 5))
        question.buttons["Start"].tap()
        let session = app.navigationBars["DIPS DAY"]
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "0 of 3 sets").exists)
        session.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["gym-tab-library"].waitForExistence(timeout: 5))
        app.buttons["gym-tab-history"].tap()
        XCTAssertTrue(element(app, labelContaining: "In progress, DIPS DAY").waitForExistence(timeout: 5))
    }

    // MARK: - Template editor

    /// The editor is open on an empty template, with the title ready to type.
    @MainActor
    private func assertTemplateEditorIsReady(_ app: XCUIApplication) {
        let editor = app.navigationBars["Create template"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["template-title"].exists)
        XCTAssertTrue(element(app, labelContaining: "No groups yet").exists)
        XCTAssertTrue(editor.buttons["Cancel"].isEnabled)
        XCTAssertTrue(editor.buttons["Save"].isEnabled)
    }

    @MainActor
    func testCreateTemplateInTheLibraryOpensTheEditor() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        let create = app.buttons["Create template"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        create.tap()
        assertTemplateEditorIsReady(app)

        // The whole row opens the keyboard, not only the text in its middle.
        app.keyboards.buttons["done"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
        app.textFields["template-title"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
            .withOffset(CGVector(dx: 0, dy: -8)).tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))

        // Nothing typed: Cancel closes it without asking.
        let editor = app.navigationBars["Create template"]
        editor.buttons["Cancel"].tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))

        // Typing needs no tap first. Cancel then asks, so nothing is lost by accident.
        create.tap()
        assertTemplateEditorIsReady(app)
        app.typeText("ARMS")
        XCTAssertEqual(app.textFields["template-title"].value as? String, "ARMS")
        editor.buttons["Cancel"].tap()
        let discard = app.buttons["Discard this template"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Discard this template?"].exists)
        discard.tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))

        // A group alone counts as a change, and a swipe down asks too. Tapping away keeps it.
        create.tap()
        assertTemplateEditorIsReady(app)
        app.buttons["Add Group"].tap()
        XCTAssertTrue(app.textFields["group-1-title"].waitForExistence(timeout: 5))
        swipeDown(editor, in: app)
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        // Between the question and the keyboard, which would take the tap.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.57)).tap()
        XCTAssertTrue(discard.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.textFields["group-1-title"].exists)

        // Taking the group out again leaves nothing to lose.
        app.buttons["Remove group 1"].tap()
        // The question can take this tap while it is still closing.
        if !app.textFields["group-1-title"].waitForNonExistence(timeout: 2) { app.buttons["Remove group 1"].tap() }
        XCTAssertTrue(app.textFields["group-1-title"].waitForNonExistence(timeout: 5))
        editor.buttons["Cancel"].tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))
        app.buttons["gym-tab-history"].tap()
    }

    @MainActor
    func testTheTemplateTitleExplainsWhatIsWrong() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        app.buttons["Create template"].tap()
        assertTemplateEditorIsReady(app)
        let duplicate = app.staticTexts["A template with this name exists"]
        let tooLong = app.staticTexts["Use 40 characters or fewer"]
        XCTAssertFalse(duplicate.exists)

        app.typeText(" legs ")
        XCTAssertTrue(duplicate.waitForExistence(timeout: 5))

        app.typeText("day")
        XCTAssertTrue(duplicate.waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.textFields["template-title"].value as? String, " legs day")

        // "legs day" is 8 characters: 32 more fit, the next one doesn't.
        app.typeText(String(repeating: "a", count: 32))
        XCTAssertFalse(tooLong.exists)
        app.typeText("a")
        XCTAssertTrue(tooLong.waitForExistence(timeout: 5))
        app.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertTrue(tooLong.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testAddingGroupsPutsTheCursorInTheNewTitle() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        app.buttons["Create template"].tap()
        assertTemplateEditorIsReady(app)

        app.buttons["Add Group"].tap()
        let firstTitle = app.textFields["group-1-title"]
        XCTAssertTrue(firstTitle.waitForExistence(timeout: 5))
        XCTAssertFalse(element(app, labelContaining: "No groups yet").exists)
        XCTAssertTrue(app.buttons["Add Exercise"].exists)
        XCTAssertTrue(waitUntil { firstTitle.value(forKey: "hasKeyboardFocus") as? Bool == true })
        app.typeText("CHEST")
        XCTAssertEqual(firstTitle.value as? String, "CHEST")

        // Too long a title says so until it fits.
        let tooLong = app.staticTexts["Use 24 characters or fewer for the title"]
        app.typeText(String(repeating: "a", count: 20))
        XCTAssertTrue(tooLong.waitForExistence(timeout: 5))
        app.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertTrue(tooLong.waitForNonExistence(timeout: 5))

        let note = app.descendants(matching: .any)["group-1-note"].firstMatch
        note.tap()
        app.typeText("Slow on the way down")
        XCTAssertEqual(note.value as? String, "Slow on the way down")

        // The next group goes below, with the cursor in it and above the keyboard.
        app.buttons["Add Group"].tap()
        let secondTitle = app.textFields["group-2-title"]
        XCTAssertTrue(secondTitle.waitForExistence(timeout: 5))
        XCTAssertTrue(waitUntil { secondTitle.value(forKey: "hasKeyboardFocus") as? Bool == true })
        app.typeText("TRI")
        XCTAssertEqual(secondTitle.value as? String, "TRI")
        XCTAssertLessThanOrEqual(secondTitle.frame.maxY, app.keyboards.firstMatch.frame.minY)
        XCTAssertGreaterThan(secondTitle.frame.minY, firstTitle.frame.maxY)
    }

    @MainActor
    func testPickingExercisesForAGroup() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        app.buttons["Create template"].tap()
        assertTemplateEditorIsReady(app)
        app.buttons["Add Group"].tap()
        let addExercise = app.buttons["Add Exercise"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: 5))

        // Today's chest workout was used last, so its exercises come first.
        addExercise.tap()
        let picker = app.navigationBars["Add exercise"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
        let incline = app.buttons["Bench Press – Incline Dumbbell"]
        XCTAssertTrue(incline.waitForExistence(timeout: 5))
        XCTAssertLessThan(app.buttons["Dips"].frame.minY, app.buttons["Lat Pulldown"].frame.minY)
        incline.tap()
        XCTAssertTrue(picker.waitForNonExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Bench Press – Incline Dumbbell").exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists)

        // Typing filters, and the next pick goes below the first.
        addExercise.tap()
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        let field = app.descendants(matching: .any)["search-field"].firstMatch
        field.tap()
        field.typeText("squat")
        XCTAssertTrue(app.buttons["Dips"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Create ‘squat’"].exists)
        app.buttons["Squat"].tap()
        XCTAssertTrue(picker.waitForNonExistence(timeout: 5))
        XCTAssertGreaterThan(
            element(app, labelContaining: "Squat").frame.minY,
            element(app, labelContaining: "Bench Press – Incline Dumbbell").frame.maxY - 1)

        // Cancel adds nothing.
        addExercise.tap()
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        picker.buttons["Cancel"].tap()
        XCTAssertTrue(picker.waitForNonExistence(timeout: 5))
        XCTAssertFalse(element(app, labelContaining: "Dips").exists)
    }

    @MainActor
    func testCreatingAnExerciseFromThePicker() throws {
        let app = launchGym(seeded: false)
        app.buttons["gym-tab-library"].tap()
        app.buttons["Create template"].tap()
        assertTemplateEditorIsReady(app)
        app.buttons["Add Group"].tap()
        let addExercise = app.buttons["Add Exercise"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: 5))
        addExercise.tap()
        let picker = app.navigationBars["Add exercise"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Create exercise"].waitForExistence(timeout: 5))

        // Nothing found: the form starts with what was typed, with the cursor in the variant.
        let field = app.descendants(matching: .any)["search-field"].firstMatch
        field.tap()
        field.typeText("Curl")
        app.buttons["Create ‘Curl’"].tap()
        let form = app.navigationBars["New exercise"]
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        let movement = app.textFields["exercise-movement"]
        let variant = app.textFields["exercise-variant"]
        XCTAssertEqual(movement.value as? String, "Curl")
        XCTAssertTrue(waitUntil { variant.value(forKey: "hasKeyboardFocus") as? Bool == true })
        app.typeText("Hammer")
        form.buttons["Add"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Curl – Hammer").waitForExistence(timeout: 5))

        // It is in the library now. A part of its name can still be a new exercise, and the form
        // needs a movement.
        addExercise.tap()
        XCTAssertTrue(app.buttons["Curl – Hammer"].waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Cur")
        XCTAssertTrue(app.buttons["Curl – Hammer"].exists)
        app.buttons["Create ‘Cur’"].tap()
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        movement.tap()
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3))
        XCTAssertFalse(form.buttons["Add"].isEnabled)

        // The same movement and variant in another case is the same exercise.
        app.typeText("CURL")
        variant.tap()
        app.typeText("hammer")
        XCTAssertTrue(element(app, labelContaining: "You already have this exercise").waitForExistence(timeout: 5))
        form.buttons["Add"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))
        addExercise.tap()
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Curl – Hammer"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "Curl – Hammer").count, 1)
    }

    @MainActor
    func testSettingAGoal() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        app.buttons["Create template"].tap()
        assertTemplateEditorIsReady(app)
        app.buttons["Add Group"].tap()
        app.buttons["Add Exercise"].tap()
        XCTAssertTrue(app.buttons["Dips"].waitForExistence(timeout: 5))
        app.buttons["Dips"].tap()
        let row = app.buttons["Dips, 3 × 10, no weight yet"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))

        // Steppers and the number pad. Typing replaces the old number, and rounds to a step.
        row.tap()
        let goal = app.navigationBars["Goal"]
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        let weight = app.textFields["Weight in pounds"]
        XCTAssertFalse(app.buttons["Decrease weight in pounds"].isEnabled)
        app.buttons["Increase weight in pounds"].tap()
        XCTAssertEqual(weight.value as? String, "5")
        app.buttons["Increase sets"].tap()
        app.textFields["Reps"].tap()
        app.typeText("8")
        weight.tap()
        app.typeText("46")
        goal.buttons["Done"].tap()
        XCTAssertTrue(goal.waitForNonExistence(timeout: 5))
        let set = app.buttons["Dips, 4 × 8 @ 45 lb"]
        XCTAssertTrue(set.waitForExistence(timeout: 5))

        // Numbers stay within their limits.
        set.tap()
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        app.textFields["Sets"].tap()
        app.typeText("99")
        app.textFields["Reps"].tap()
        XCTAssertEqual(app.textFields["Sets"].value as? String, "10")
        XCTAssertFalse(app.buttons["Increase sets"].isEnabled)

        // Bodyweight takes the place of the weight.
        app.switches["Bodyweight (BW)"].switches.firstMatch.tap()
        XCTAssertTrue(weight.waitForNonExistence(timeout: 5))
        goal.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Dips, 10 × 8 @ BW"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSavingATemplateAsksForWhatIsMissing() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        app.buttons["Create template"].tap()
        assertTemplateEditorIsReady(app)
        let editor = app.navigationBars["Create template"]
        let save = editor.buttons["Save"]
        func reason(_ text: String) -> XCUIElement { app.staticTexts[text] }
        func hasFocus(_ field: XCUIElement) -> Bool {
            waitUntil { field.value(forKey: "hasKeyboardFocus") as? Bool == true }
        }

        // Nothing is called missing until Save is tapped. Then the cursor is in the title.
        XCTAssertFalse(reason("Give the template a title").exists)
        app.keyboards.buttons["done"].tap()
        save.tap()
        XCTAssertTrue(reason("Give the template a title").waitForExistence(timeout: 5))
        XCTAssertTrue(reason("Add at least one group").exists)
        XCTAssertTrue(hasFocus(app.textFields["template-title"]))
        app.typeText("ARMS")
        XCTAssertTrue(reason("Give the template a title").waitForNonExistence(timeout: 5))

        // A new group isn't called wrong before the next Save.
        app.buttons["Add Group"].tap()
        let groupTitle = app.textFields["group-1-title"]
        XCTAssertTrue(hasFocus(groupTitle))
        XCTAssertFalse(reason("Give the group a title").exists)
        save.tap()
        XCTAssertTrue(reason("Give the group a title").waitForExistence(timeout: 5))
        XCTAssertTrue(hasFocus(groupTitle))
        app.typeText("TRI")
        XCTAssertTrue(reason("Add at least one exercise").waitForExistence(timeout: 5))

        app.buttons["Add Exercise"].tap()
        XCTAssertTrue(app.buttons["Dips"].waitForExistence(timeout: 5))
        app.buttons["Dips"].tap()
        let dips = app.buttons["Dips, 3 × 10, no weight yet"]
        XCTAssertTrue(dips.waitForExistence(timeout: 5))
        save.tap()
        XCTAssertTrue(reason("Set a weight or bodyweight").waitForExistence(timeout: 5))
        dips.tap()
        let goal = app.navigationBars["Goal"]
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        app.switches["Bodyweight (BW)"].switches.firstMatch.tap()
        goal.buttons["Done"].tap()
        XCTAssertTrue(goal.waitForNonExistence(timeout: 5))
        XCTAssertFalse(reason("Set a weight or bodyweight").exists)

        // Complete: it closes, and the template is first in the Library. It only offers to start a
        // workout when the editor was opened for that.
        save.tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.alerts["Start this workout now?"].waitForExistence(timeout: 1))
        let arms = element(app, labelContaining: "ARMS")
        XCTAssertTrue(arms.waitForExistence(timeout: 5))
        for other in ["CHEST and TRI", "LEGS"] {
            XCTAssertLessThan(arms.frame.minY, element(app, labelContaining: other).frame.minY)
        }
    }

    @MainActor
    func testEditingATemplateLeavesPastWorkoutsAlone() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        let legs = app.buttons["LEGS"]
        XCTAssertTrue(legs.waitForExistence(timeout: 5))
        legs.tap()

        // Filled in, without the keyboard. Nothing changed, so Cancel doesn't ask.
        let editor = app.navigationBars["Edit template"]
        let title = app.textFields["template-title"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        XCTAssertEqual(title.value as? String, "LEGS")
        XCTAssertEqual(app.textFields["group-1-title"].value as? String, "Main")
        XCTAssertTrue(app.buttons["Squat, 5 × 5 @ 225 lb"].exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        editor.buttons["Cancel"].tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))

        // Changes are asked about, and discarding them keeps the template as it was.
        func rename() {
            legs.tap()
            XCTAssertTrue(editor.waitForExistence(timeout: 5))
            title.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
            app.typeText(" DAY")
            XCTAssertEqual(title.value as? String, "LEGS DAY")
        }
        rename()
        editor.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Discard changes"].waitForExistence(timeout: 5))
        app.buttons["Discard changes"].tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))
        XCTAssertTrue(legs.exists)

        rename()
        app.buttons["Squat, 5 × 5 @ 225 lb"].tap()
        let goal = app.navigationBars["Goal"]
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        app.buttons["Increase weight in pounds"].tap()
        goal.buttons["Done"].tap()
        XCTAssertTrue(goal.waitForNonExistence(timeout: 5))
        editor.buttons["Save"].tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))
        let renamed = app.buttons["LEGS DAY"]
        XCTAssertTrue(renamed.waitForExistence(timeout: 5))
        XCTAssertFalse(legs.exists)
        renamed.tap()
        XCTAssertTrue(app.buttons["Squat, 5 × 5 @ 230 lb"].waitForExistence(timeout: 5))
        editor.buttons["Cancel"].tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))

        // Past workouts keep the old name.
        app.buttons["gym-tab-history"].tap()
        XCTAssertNotNil(tappable(app, labelContaining: "LEGS"))
        XCTAssertFalse(element(app, labelContaining: "LEGS DAY").exists)
    }

    @MainActor
    func testSwipingATemplateDeletesItAfterConfirming() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        let legs = app.buttons["LEGS"]
        XCTAssertTrue(legs.waitForExistence(timeout: 5))
        let confirm = app.buttons["Delete template"]
        func swipeLeft(to dx: CGFloat) {
            legs.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).press(
                forDuration: 0.05, thenDragTo: legs.coordinate(withNormalizedOffset: CGVector(dx: dx, dy: 0.5)),
                withVelocity: .slow, thenHoldForDuration: 0.2)
        }

        // A short swipe shows the button. Tapping away from the question keeps the template.
        swipeLeft(to: 0.5)
        let remove = app.buttons["Remove LEGS"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Delete LEGS?"].exists)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5))
        XCTAssertTrue(legs.exists)

        // A long swipe asks too.
        swipeLeft(to: 0.05)
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(legs.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["SHOULDERS"].exists)

        // Its workouts stay in History.
        app.buttons["gym-tab-history"].tap()
        XCTAssertNotNil(tappable(app, labelContaining: "LEGS, "))
    }

    @MainActor
    func testReorderingExercisesAndGroups() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        app.buttons["Create template"].tap()
        assertTemplateEditorIsReady(app)

        func pick(_ exercise: String, inGroup group: Int) {
            app.buttons.matching(identifier: "Add Exercise").element(boundBy: group).tap()
            XCTAssertTrue(app.buttons[exercise].waitForExistence(timeout: 5))
            app.buttons[exercise].tap()
            XCTAssertTrue(app.navigationBars["Add exercise"].waitForNonExistence(timeout: 5))
        }
        func handle(_ name: String) -> XCUIElement { app.buttons["Reorder \(name)"] }
        func drag(_ name: String, to other: XCUIElement, dy: CGFloat) {
            let end = other.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: dy))
            handle(name).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.2, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        func assertOrder(_ names: [String], line: UInt = #line) {
            let tops = names.map { handle($0).frame.minY }
            XCTAssertEqual(tops, tops.sorted(), "\(names)", line: line)
        }

        // Nothing to reorder with one exercise.
        app.buttons["Add Group"].tap()
        app.typeText("CHEST")
        pick("Dips", inGroup: 0)
        XCTAssertFalse(handle("Dips").exists)
        pick("Cable Fly", inGroup: 0)
        assertOrder(["Dips", "Cable Fly"])

        // Within a group, and into another one.
        drag("Dips", to: handle("Cable Fly"), dy: 0.9)
        assertOrder(["Cable Fly", "Dips"])
        app.buttons["Add Group"].tap()
        app.typeText("TRI")
        pick("Pull-up", inGroup: 1)
        assertOrder(["group 1", "Cable Fly", "Dips", "group 2", "Pull-up"])
        drag("Cable Fly", to: handle("Pull-up"), dy: 0.9)
        assertOrder(["group 1", "Dips", "group 2", "Pull-up", "Cable Fly"])

        // A group moves with its exercises.
        drag("group 2", to: app.textFields["template-title"], dy: 0.5)
        assertOrder(["group 1", "Pull-up", "Cable Fly", "group 2", "Dips"])
        XCTAssertEqual(app.textFields["group-1-title"].value as? String, "TRI")
        XCTAssertEqual(app.textFields["group-2-title"].value as? String, "CHEST")
    }

    @MainActor
    func testRemovingExercisesAndGroups() throws {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        app.buttons["Create template"].tap()
        assertTemplateEditorIsReady(app)

        func pick(_ exercise: String) {
            app.buttons["Add Exercise"].firstMatch.tap()
            XCTAssertTrue(app.buttons[exercise].waitForExistence(timeout: 5))
            app.buttons[exercise].tap()
            XCTAssertTrue(app.navigationBars["Add exercise"].waitForNonExistence(timeout: 5))
        }
        func row(_ exercise: String) -> XCUIElement { app.buttons["\(exercise), 3 × 10, no weight yet"] }
        func swipeLeft(_ exercise: String, to dx: CGFloat) {
            let row = row(exercise)
            row.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
                .press(
                    forDuration: 0.05, thenDragTo: row.coordinate(withNormalizedOffset: CGVector(dx: dx, dy: 0.5)),
                    withVelocity: .slow, thenHoldForDuration: 0.2)
        }

        app.buttons["Add Group"].tap()
        app.typeText("CHEST")
        pick("Dips")
        pick("Cable Fly")
        pick("Bench Press")

        // A short swipe shows the button. A tap on the row closes it again.
        swipeLeft("Dips", to: 0.55)
        let remove = app.buttons["Remove Dips"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["Goal"].exists)
        row("Dips").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(remove.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["Goal"].exists)

        // Opening one row closes another, and the button removes it.
        swipeLeft("Dips", to: 0.55)
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        swipeLeft("Cable Fly", to: 0.55)
        XCTAssertTrue(app.buttons["Remove Cable Fly"].waitForExistence(timeout: 5))
        XCTAssertTrue(remove.waitForNonExistence(timeout: 5))
        app.buttons["Remove Cable Fly"].tap()
        XCTAssertTrue(row("Cable Fly").waitForNonExistence(timeout: 5))

        // A long swipe removes at once.
        swipeLeft("Bench Press", to: 0.05)
        XCTAssertTrue(row("Bench Press").waitForNonExistence(timeout: 5))
        XCTAssertTrue(row("Dips").exists)

        // An empty group goes right away, even while its title is being typed.
        app.buttons["Add Group"].tap()
        app.typeText("TRI")
        app.buttons["Remove group 2"].tap()
        XCTAssertTrue(app.textFields["group-2-title"].waitForNonExistence(timeout: 5))

        // One with exercises asks first.
        app.buttons["Remove group 1"].tap()
        let confirm = app.buttons["Remove group"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Remove CHEST?"].exists)
        confirm.tap()
        XCTAssertTrue(row("Dips").waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Add Group"].waitForExistence(timeout: 5))

        // The exercises are still in the library.
        app.buttons["Add Group"].tap()
        app.buttons["Add Exercise"].tap()
        for exercise in ["Dips", "Cable Fly", "Bench Press"] {
            XCTAssertTrue(app.buttons[exercise].waitForExistence(timeout: 5), exercise)
        }
    }

    // MARK: - Logging a workout

    /// Opens the sample workout in progress: CHEST and TRI, with 2 of 4 bench press sets logged.
    @MainActor
    private func resumeSampleWorkout() -> XCUIApplication {
        let app = launchGym(seeded: true)
        app.buttons["Resume"].tap()
        XCTAssertTrue(app.navigationBars["CHEST and TRI"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func testTheSessionScreenShowsThePlanAndLeavingKeepsItInProgress() throws {
        let app = resumeSampleWorkout()

        XCTAssertTrue(app.descendants(matching: .any)["gym-session-timer"].firstMatch.exists)
        XCTAssertTrue(app.buttons["Finish"].isHittable)
        for text in ["Superset", "Bench Press, Goal 4 × 8 · 185 lb, 2 of 4 sets", "Goal 3 × 10 · 60 lb, 0 of 3 sets"] {
            XCTAssertTrue(element(app, labelContaining: text).exists, text)
        }

        // Finish asks first.
        app.buttons["Finish"].tap()
        XCTAssertTrue(app.buttons["Finish workout"].waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        XCTAssertTrue(app.buttons["Finish workout"].waitForNonExistence(timeout: 5))

        app.navigationBars["CHEST and TRI"].buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Resume"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testExpandingAnExerciseAndLoggingSets() throws {
        let app = resumeSampleWorkout()
        let reps = app.textFields["Next set reps"]
        let weight = app.textFields["Next set weight in pounds"]

        // Filled in from the last set, so one tap logs it.
        app.buttons["Add set to Bench Press"].tap()
        XCTAssertTrue(app.staticTexts["From set 2"].waitForExistence(timeout: 5))
        XCTAssertEqual(reps.value as? String, "8")
        XCTAssertEqual(weight.value as? String, "185")
        app.buttons["Log set 3"].tap()
        XCTAssertTrue(app.staticTexts["From set 3"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Set 3, 8 reps at 185 pounds").exists)
        XCTAssertTrue(element(app, labelContaining: "3 of 4 sets, 24 total reps").exists)

        // Steps of 1 and 5, and any weight can be typed.
        app.buttons["Decrease next set reps"].tap()
        app.buttons["Increase next set weight in pounds"].tap()
        XCTAssertEqual(reps.value as? String, "7")
        XCTAssertEqual(weight.value as? String, "190")
        weight.tap()
        app.typeText("192.5")
        // The number pad doesn't cover the button.
        XCTAssertTrue(
            waitUntil { app.buttons["Log set 4"].frame.maxY < app.keyboards.firstMatch.frame.minY })
        app.buttons["Log set 4"].tap()
        XCTAssertTrue(element(app, labelContaining: "Set 4, 7 reps at 192.5 pounds").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "top weight 192.5 pounds").exists)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))

        // Past the goal.
        app.buttons["Log set 5"].tap()
        XCTAssertTrue(element(app, labelContaining: "5 of 4 sets").waitForExistence(timeout: 5))

        // Another exercise takes over. It has no set yet today, so it starts from last time.
        app.buttons["Add set to Dips"].tap()
        XCTAssertTrue(app.staticTexts["From last time"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Log set 6"].exists)
        XCTAssertFalse(weight.exists)
        XCTAssertTrue(app.staticTexts["Bodyweight"].exists)
        XCTAssertTrue(waitUntil { app.buttons["Log set 1"].isHittable })
        app.buttons["Log set 1"].tap()
        XCTAssertTrue(element(app, labelContaining: "reps, bodyweight").waitForExistence(timeout: 5))
    }

    @MainActor
    func testAddingExercisesToAGroupOrANewGroup() throws {
        let app = resumeSampleWorkout()

        // To a group: the goal starts from the last time.
        app.buttons["Add Exercise"].tap()
        app.buttons["Triceps"].tap()
        app.buttons["Squat"].tap()
        XCTAssertTrue(app.staticTexts["Goal"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["Sets"].value as? String, "5")
        XCTAssertEqual(app.textFields["Weight in pounds"].value as? String, "225")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Log set 1"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Squat, Goal 5 × 5 · 225 lb").exists)

        // To a new group, named first.
        app.buttons["Add Exercise"].tap()
        app.buttons["New group…"].tap()
        XCTAssertFalse(app.alerts.buttons["Next"].isEnabled)
        app.alerts.textFields.firstMatch.typeText("Core")
        app.alerts.buttons["Next"].tap()
        app.buttons["Face Pull"].tap()
        XCTAssertTrue(app.staticTexts["Goal"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Log set 1"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Face Pull, Goal 3 × 15 · 40 lb").exists)
        XCTAssertTrue(app.staticTexts["Core"].exists)

        // Cancelling the goal adds nothing.
        app.buttons["Add Exercise"].tap()
        app.buttons["Core"].tap()
        app.buttons["Squat"].tap()
        XCTAssertTrue(app.staticTexts["Goal"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(waitUntil { !app.staticTexts["Goal"].exists })
        XCTAssertEqual(app.buttons.matching(labelContaining: "Squat, Goal").count, 1)
    }

    @MainActor
    func testReorderingAndRemovingDuringAWorkout() throws {
        let app = resumeSampleWorkout()
        app.buttons["Edit plan"].tap()
        XCTAssertTrue(app.navigationBars["Edit plan"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.textFields["template-title"].exists)

        // Triceps first.
        let handle = app.buttons["Reorder group 2"]
        handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
            forDuration: 0.2,
            thenDragTo: app.buttons["Reorder group 1"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)),
            withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(waitUntil { app.textFields["group-1-title"].value as? String == "Triceps" })

        // Bench Press has logged sets, so removing it asks before saving.
        let bench = app.buttons["Bench Press, 4 × 8 @ 185 lb"]
        bench.swipeLeft()
        app.buttons["Remove Bench Press"].tap()
        XCTAssertTrue(bench.waitForNonExistence(timeout: 5))
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Remove Bench Press?"].waitForExistence(timeout: 5))
        app.buttons["Remove and save"].tap()
        XCTAssertTrue(app.navigationBars["Edit plan"].waitForNonExistence(timeout: 5))

        XCTAssertFalse(element(app, labelContaining: "Bench Press, Goal 4 × 8").exists)
        let triceps = app.staticTexts["Triceps"]
        let chest = app.staticTexts["Chest"]
        XCTAssertTrue(triceps.exists && chest.exists)
        XCTAssertLessThan(triceps.frame.minY, chest.frame.minY)
    }

    @MainActor
    func testTheWorkoutNoteSavesAsItIsTyped() throws {
        let app = resumeSampleWorkout()
        let note = app.textViews["Workout note"].exists ? app.textViews["Workout note"] : app.textFields["Workout note"]
        for _ in 0..<8 where !note.isHittable { app.swipeUp() }
        note.tap()
        XCTAssertTrue(hasFocus(note))
        app.typeText("Good sleep\nShoulder fine")
        app.buttons["Hide keyboard"].tap()

        // Leaving and coming back shows it, without anything else saving it.
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Resume"].tap()
        XCTAssertTrue(app.navigationBars["CHEST and TRI"].waitForExistence(timeout: 5))
        for _ in 0..<8 where !note.isHittable { app.swipeUp() }
        XCTAssertEqual(note.value as? String, "Good sleep\nShoulder fine")
    }

    @MainActor
    func testForceQuittingDuringAWorkoutLosesNothing() throws {
        let store = ["-debug.testStore", "ui-\(UUID().uuidString)"]
        var app = launchGym(seeded: true, extraArguments: store)
        app.buttons["Resume"].tap()
        app.buttons["Add set to Bench Press"].tap()
        tapWhenSettled(app.buttons["Log set 3"])
        XCTAssertTrue(element(app, labelContaining: "Set 3, 8 reps at 185 pounds").waitForExistence(timeout: 5))

        // Killed straight away, the way the app switcher does.
        app.terminate()
        app = launchGym(seeded: true, extraArguments: store)
        XCTAssertTrue(app.buttons["Resume"].waitForExistence(timeout: 5))
        app.buttons["Resume"].tap()
        XCTAssertTrue(
            element(app, labelContaining: "Bench Press, Goal 4 × 8 · 185 lb, 3 of 4 sets").waitForExistence(timeout: 5))
    }

    @MainActor
    func testFinishingShowsTheSummaryAndReturnsToHistory() throws {
        let app = resumeSampleWorkout()

        app.buttons["Finish"].tap()
        XCTAssertTrue(app.staticTexts["Finish with sets remaining?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["14 goal sets aren't logged yet."].exists)
        app.buttons["Finish workout"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["gym-workout-summary"].waitForExistence(timeout: 5))
        for text in ["Exercises completed", "0 of 5", "Total sets", "Total reps", "16", "Bench Press, 2 of 4 sets"] {
            XCTAssertTrue(element(app, labelContaining: text).exists, text)
        }
        // Nothing in the plan changed, so there's nothing to ask.
        XCTAssertFalse(app.staticTexts["Update template?"].exists)

        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["gym-tab-history"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["gym-tab-history"].isSelected)
        XCTAssertFalse(app.buttons["Resume"].exists)
        XCTAssertTrue(element(app, labelContaining: "CHEST and TRI").exists)
    }

    @MainActor
    func testUpdatingTheTemplateAfterChangingThePlan() throws {
        let app = resumeSampleWorkout()
        app.buttons["Add Exercise"].tap()
        app.buttons["Triceps"].tap()
        app.buttons["Squat"].tap()
        XCTAssertTrue(app.staticTexts["Goal"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Log set 1"].waitForExistence(timeout: 5))

        app.buttons["Finish"].tap()
        app.buttons["Finish workout"].tap()
        XCTAssertTrue(app.staticTexts["Update template?"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Added Squat to Triceps").exists)
        app.buttons["Update template"].tap()
        XCTAssertTrue(element(app, labelContaining: "Template updated").waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        // The next CHEST and TRI starts with Squat.
        app.buttons["gym-tab-library"].tap()
        element(app, labelContaining: "CHEST and TRI").tap()
        XCTAssertTrue(app.buttons["Squat, 5 × 5 @ 225 lb"].waitForExistence(timeout: 5))
    }

    /// Taps a button once it stops moving. Opening an exercise scrolls it into view.
    @MainActor
    private func tapWhenSettled(_ button: XCUIElement) {
        var last = CGRect.null
        XCTAssertTrue(
            waitUntil {
                let frame = button.frame
                defer { last = frame }
                Thread.sleep(forTimeInterval: 0.2)
                return button.isHittable && frame == last
            })
        button.tap()
    }

    @MainActor
    private func hasFocus(_ field: XCUIElement) -> Bool {
        waitUntil { field.value(forKey: "hasKeyboardFocus") as? Bool == true }
    }

    @MainActor
    func testNotesAndChangingOrDeletingSets() throws {
        let app = resumeSampleWorkout()
        app.buttons["Add set to Bench Press"].tap()

        // A note for the next set goes with it.
        tapWhenSettled(app.buttons["Add a note to set 3"])
        XCTAssertTrue(hasFocus(app.textFields["Note for set 3"]))
        app.typeText("Paused")
        app.buttons["Log set 3"].tap()
        XCTAssertTrue(element(app, labelContaining: "Set 3, 8 reps at 185 pounds").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Paused").exists)
        XCTAssertTrue(app.buttons["Add a note to set 4"].exists)
        tapWhenSettled(app.buttons["Add a note to set 4"])
        XCTAssertTrue(hasFocus(app.textFields["Note for set 4"]))
        XCTAssertLessThan(app.buttons["Log set 4"].frame.maxY, app.keyboards.firstMatch.frame.minY)
        app.textFields["Note for set 4"].typeText("\n")
        XCTAssertTrue(app.buttons["Add a note to set 4"].waitForExistence(timeout: 5))

        // A logged set opens for changes in place, and the steppers for the next set go away.
        tapWhenSettled(app.buttons.matching(labelContaining: "Set 1, 8 reps").firstMatch)
        XCTAssertTrue(app.buttons["Done with set 1"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Log set 4"].exists)
        app.buttons["Decrease set 1 reps"].tap()
        app.buttons["Increase set 1 weight in pounds"].tap()
        app.textFields["Note for set 1"].tap()
        XCTAssertTrue(hasFocus(app.textFields["Note for set 1"]))
        app.typeText("Easy\n")
        app.buttons["Done with set 1"].tap()
        XCTAssertTrue(element(app, labelContaining: "Set 1, 7 reps at 190 pounds").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Easy").exists)
        XCTAssertTrue(element(app, labelContaining: "3 of 4 sets, 23 total reps, top weight 190 pounds").exists)

        // Swiping deletes; the rest move up a number.
        let second = app.buttons.matching(labelContaining: "Set 2, 8 reps").firstMatch
        second.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
            .press(
                forDuration: 0.05, thenDragTo: second.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)),
                withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertTrue(element(app, labelContaining: "2 of 4 sets").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Set 2, 8 reps at 185 pounds, ").exists)
        XCTAssertTrue(app.buttons["Log set 3"].exists)

        // Exercise and group notes.
        tapWhenSettled(app.buttons["Add exercise note"])
        XCTAssertTrue(hasFocus(app.textFields["Note for Bench Press"]))
        app.typeText("Belt on\n")
        XCTAssertTrue(app.buttons["Note for Bench Press, Belt on"].waitForExistence(timeout: 5))
        app.swipeDown(velocity: .slow)
        tapWhenSettled(app.buttons["Add a note to Chest"])
        XCTAssertTrue(hasFocus(app.textFields["Note for Chest"]))
        app.typeText("Go heavy\n")
        XCTAssertTrue(app.buttons["Note for Chest, Go heavy"].waitForExistence(timeout: 5))

        // All of it is saved: it is still there after leaving and coming back.
        app.navigationBars["CHEST and TRI"].buttons.firstMatch.tap()
        app.buttons["Resume"].tap()
        XCTAssertTrue(app.buttons["Note for Chest, Go heavy"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Belt on").exists)
        app.buttons["Add set to Bench Press"].tap()
        XCTAssertTrue(element(app, labelContaining: "Set 1, 7 reps at 190 pounds, ").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Easy").exists)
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
        // Only an unfinished workout can be finished.
        XCTAssertTrue(app.buttons["Finish"].exists)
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

    // MARK: - Settings and backup (M8)

    /// Leaves Gym for Home and opens Settings.
    @MainActor
    private func openSettings(_ app: XCUIApplication) {
        if app.navigationBars["Gym"].exists { app.navigationBars["Gym"].buttons.firstMatch.tap() }
        app.buttons["settings-button"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSettingsSaveAtOnceAndApplyWithoutARestart() throws {
        let app = launchGym(seeded: true)
        openSettings(app)
        XCTAssertTrue(app.staticTexts["Version"].exists)
        XCTAssertTrue(app.staticTexts["Install expires"].exists)
        XCTAssertTrue(app.buttons["Source on GitHub"].exists)
        app.buttons["settings-weight-step"].tap()
        app.buttons["10 lb"].tap()
        let haptics = app.switches["settings-haptics"]
        XCTAssertEqual(haptics.value as? String, "1")
        haptics.switches.firstMatch.tap()
        XCTAssertEqual(haptics.value as? String, "0")
        app.navigationBars["Settings"].buttons["Done"].tap()

        // The new step applies to the workout without a restart.
        app.buttons["space-gym"].tap()
        app.buttons["Resume"].tap()
        app.buttons["Add set to Bench Press"].tap()
        let weight = app.textFields["Next set weight in pounds"]
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        XCTAssertEqual(weight.value as? String, "185")
        app.buttons["Increase next set weight in pounds"].tap()
        XCTAssertEqual(weight.value as? String, "195")

        // Still set after a force-quit.
        app.terminate()
        app.launchArguments.removeAll { $0 == "-debug.resetSettings" }
        app.launch()
        app.buttons["settings-button"].tap()
        XCTAssertTrue(app.buttons["settings-weight-step"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["settings-weight-step"].label.contains("10 lb"))
        XCTAssertEqual(app.switches["settings-haptics"].value as? String, "0")
    }

    @MainActor
    func testExportOpensTheShareSheetAndImportPreviewsThenMergesOrReplaces() throws {
        let app = launchGym(seeded: true, extraArguments: ["-debug.importFromDocuments", "YES"])
        openSettings(app)
        XCTAssertTrue(app.descendants(matching: .any)["settings-backup-reminder"].exists)
        XCTAssertTrue(element(app, labelContaining: "Last backup, Never").exists)

        app.buttons["Export backup"].tap()
        let share = app.otherElements["ActivityListView"]
        XCTAssertTrue(share.waitForExistence(timeout: 10))
        // Cancelled, so it isn't a backup yet.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
        XCTAssertTrue(share.waitForNonExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Last backup, Never").exists)

        // Merging the file just written finds nothing new.
        app.buttons["Import backup"].tap()
        XCTAssertTrue(app.navigationBars["Import backup"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Workouts, 31").exists)
        app.buttons["Merge"].tap()
        let done = app.alerts["Import finished"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertTrue(done.staticTexts.matching(labelContaining: "Nothing new to add. Skipped").firstMatch.exists)
        done.buttons.firstMatch.tap()

        // Replace asks first.
        app.buttons["Import backup"].tap()
        XCTAssertTrue(app.navigationBars["Import backup"].waitForExistence(timeout: 5))
        app.buttons["Replace all"].tap()
        app.sheets.buttons["Replace all"].firstMatch.tap()
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertTrue(done.staticTexts.matching(labelContaining: "Restored").firstMatch.exists)
    }

    // MARK: - Exercise library (M9)

    /// Opens Library › Exercises on sample data.
    @MainActor
    private func openExercises() -> XCUIApplication {
        let app = launchGym(seeded: true)
        app.buttons["gym-tab-library"].tap()
        app.buttons["Exercises"].tap()
        XCTAssertTrue(app.buttons["New exercise"].waitForExistence(timeout: 5))
        return app
    }

    /// Adds an exercise from the Exercises list.
    @MainActor
    private func addExercise(_ movement: String, in app: XCUIApplication) {
        app.buttons["New exercise"].tap()
        let form = app.navigationBars["New exercise"]
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        let field = app.textFields["exercise-movement"]
        XCTAssertTrue(waitUntil { field.value(forKey: "hasKeyboardFocus") as? Bool == true })
        app.typeText(movement)
        form.buttons["Add"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testTheExercisesListSearchesAndAddsExercises() throws {
        let app = openExercises()
        XCTAssertTrue(app.buttons["Curl – Hammer"].exists)
        XCTAssertTrue(app.buttons["Curl – Hammer"].label.contains("Used "))
        XCTAssertTrue(app.staticTexts["Bench Press"].exists)

        // Search finds a movement or a variant.
        _ = search(app, for: "hammer")
        XCTAssertTrue(app.buttons["Curl – Hammer"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Squat"].isHittable)
        cancelSearch(app)

        addExercise("Zercher Squat", in: app)
        let added = app.buttons["Zercher Squat"]
        XCTAssertTrue(added.waitForExistence(timeout: 5))
        XCTAssertTrue(added.label.contains("Not used yet"))

        // The switch is remembered.
        app.buttons["gym-tab-history"].tap()
        app.buttons["gym-tab-library"].tap()
        XCTAssertTrue(app.buttons["Zercher Squat"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testRenamingAnExerciseRenamesItInHistoryAndOffersAMergeForATakenName() throws {
        let app = openExercises()
        app.buttons["Squat"].tap()
        XCTAssertTrue(app.navigationBars["Edit exercise"].waitForExistence(timeout: 5))
        let movement = app.textFields["exercise-movement"]
        movement.tap()
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5) + "Back Squat")
        app.navigationBars["Edit exercise"].buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Back Squat"].waitForExistence(timeout: 5))

        app.buttons["gym-tab-history"].tap()
        app.buttons.matching(labelContaining: "LEGS, ").firstMatch.tap()
        XCTAssertTrue(element(app, labelContaining: "Back Squat").waitForExistence(timeout: 5))
        app.navigationBars["LEGS"].buttons.firstMatch.tap()

        // The name of another exercise offers to merge instead.
        app.buttons["gym-tab-library"].tap()
        app.buttons["Back Squat"].tap()
        movement.tap()
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "leg press")
        app.navigationBars["Edit exercise"].buttons["Save"].tap()
        let merge = app.alerts["Merge with Leg Press?"]
        XCTAssertTrue(merge.waitForExistence(timeout: 5))
        merge.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Edit exercise"].exists)
    }

    @MainActor
    func testPossibleDuplicatesMergeIntoTheNameKept() throws {
        let app = openExercises()
        XCTAssertFalse(app.descendants(matching: .any)["possible-duplicates"].exists)
        addExercise("calf-raise", in: app)
        let duplicates = app.buttons.matching(labelContaining: "Calf Raise · calf-raise").firstMatch
        XCTAssertTrue(duplicates.waitForExistence(timeout: 5))

        duplicates.tap()
        let sheet = app.navigationBars["Merge exercises"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        XCTAssertFalse(sheet.buttons["Merge"].isEnabled)
        app.buttons.matching(labelContaining: "Calf Raise, Used").firstMatch.tap()
        sheet.buttons["Merge"].tap()
        XCTAssertTrue(app.staticTexts["Merge into Calf Raise?"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Updates 0 templates and 0 sessions").exists)
        app.sheets.buttons["Merge"].firstMatch.tap()

        XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))
        XCTAssertTrue(duplicates.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["calf-raise"].exists)
        XCTAssertTrue(app.buttons["Calf Raise"].exists)
    }

    @MainActor
    func testOnlyUnusedExercisesDeleteWithASwipe() throws {
        let app = openExercises()
        addExercise("Arnold Press", in: app)
        let unused = app.buttons["Arnold Press"]
        XCTAssertTrue(unused.waitForExistence(timeout: 5))
        unused.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).press(
            forDuration: 0.05, thenDragTo: unused.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)),
            withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertTrue(unused.waitForNonExistence(timeout: 5))

        let used = app.buttons["Barbell Row"]
        XCTAssertTrue(waitUntil { used.isHittable })
        used.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).press(
            forDuration: 0.05, thenDragTo: used.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)),
            withVelocity: .slow, thenHoldForDuration: 0.2)
        let alert = app.alerts["Can't delete Barbell Row"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts.matching(labelContaining: "Used in").firstMatch.exists)
        alert.buttons["Merge…"].tap()
        XCTAssertTrue(app.navigationBars["Merge exercises"].waitForExistence(timeout: 5))
        app.navigationBars["Merge exercises"].buttons["Cancel"].tap()
        XCTAssertTrue(used.waitForExistence(timeout: 5))
    }

    // MARK: - Edge cases (M10)

    @MainActor
    func testAWorkoutLeftRunningAsksToFinish() throws {
        let app = XCUIApplication()
        app.launchArguments += [
            "-debug.testStore", "abandoned-\(UUID().uuidString)", "-debug.seedSampleData", "YES",
            "-debug.disableAnimations", "YES", "-debug.sampleWorkoutMinutesAgo", "600",
        ]
        app.launch()
        let ask = app.alerts["Finish this workout?"]
        XCTAssertTrue(ask.waitForExistence(timeout: 10))
        XCTAssertTrue(ask.staticTexts.matching(labelContaining: "no new set for 8 hours").firstMatch.exists)
        XCTAssertFalse(ask.buttons["Discard"].exists)

        // Keep going: it stays in progress and opening it doesn't ask again.
        ask.buttons["Keep going"].tap()
        app.buttons["space-gym"].tap()
        app.buttons["gym-tab-history"].tap()
        app.buttons["Resume"].tap()
        XCTAssertTrue(app.navigationBars["CHEST and TRI"].waitForExistence(timeout: 5))
        XCTAssertFalse(ask.waitForExistence(timeout: 2))

        // Opening the app again asks again. Finish ends it at its last set.
        app.terminate()
        app.launch()
        XCTAssertTrue(ask.waitForExistence(timeout: 10))
        ask.buttons["Finish"].tap()
        XCTAssertTrue(ask.waitForNonExistence(timeout: 5))
        if !app.buttons["gym-tab-history"].exists { app.buttons["space-gym"].tap() }
        app.buttons["gym-tab-history"].tap()
        XCTAssertFalse(app.buttons["Resume"].waitForExistence(timeout: 2))
        let row = try XCTUnwrap(tappable(app, labelContaining: "CHEST and TRI, "))
        XCTAssertFalse(row.label.contains("10h"))
    }

    @MainActor
    func testAPastWorkoutSavesAsATemplateAndLosesEditTemplateWhenItsTemplateIsDeleted() throws {
        let app = launchGym(seeded: true)
        app.buttons.matching(labelContaining: "BACK and BI, ").firstMatch.tap()
        let bar = app.navigationBars["BACK and BI"]
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, labelContaining: "Time, ").exists)
        bar.buttons["More"].tap()
        XCTAssertTrue(app.buttons["Edit template"].waitForExistence(timeout: 5))
        app.buttons["Save as template"].tap()
        let editor = app.navigationBars["Create template"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["Template title"].value as? String, "BACK and BI 2")
        editor.buttons["Save"].tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))
        bar.buttons.firstMatch.tap()

        // Delete the original template.
        app.buttons["gym-tab-library"].tap()
        XCTAssertTrue(app.buttons["BACK and BI 2"].waitForExistence(timeout: 5))
        let original = app.buttons["BACK and BI"]
        original.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).press(
            forDuration: 0.05, thenDragTo: original.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)),
            withVelocity: .slow, thenHoldForDuration: 0.2)
        app.buttons["Delete template"].tap()
        XCTAssertTrue(original.waitForNonExistence(timeout: 5))

        // Its workouts stay, without Edit template.
        app.buttons["gym-tab-history"].tap()
        app.buttons.matching(labelContaining: "BACK and BI, ").firstMatch.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        bar.buttons["More"].tap()
        XCTAssertTrue(app.buttons["Save as template"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Edit template"].exists)
    }
}

extension XCUIElementQuery {
    /// Elements whose label contains `text`, for views that merge several texts into one element.
    fileprivate func matching(labelContaining text: String) -> XCUIElementQuery {
        matching(NSPredicate(format: "label CONTAINS %@", text))
    }
}
