import SwiftData
import Testing

@testable import Habits

@MainActor
struct TemplateDraftTests {
    @Test func aNewDraftIsEmpty() {
        #expect(TemplateDraft().isEmpty)
    }

    @Test func spacesAloneAreNothingToKeep() {
        #expect(TemplateDraft(title: "  \n").isEmpty)
    }

    @Test func aTypedTitleIsWorthKeeping() {
        #expect(!TemplateDraft(title: "CHEST and TRI").isEmpty)
    }

    // MARK: - Groups

    @Test func addingAGroupAppendsAnEmptyOne() {
        var draft = TemplateDraft()
        let first = draft.addGroup()
        draft.groups[0].title = "CHEST"
        let second = draft.addGroup()

        #expect(draft.groups.map(\.id) == [first, second])
        #expect(draft.groups.map(\.title) == ["CHEST", ""])
        #expect(draft.groups[1].note.isEmpty)
    }

    @Test func aGroupIsWorthKeeping() {
        var draft = TemplateDraft()
        _ = draft.addGroup()
        #expect(!draft.isEmpty)
    }

    @Test func aGroupTitleHasOneToTwentyFourCharacters() {
        func problems(title: String) -> [TemplateDraft.GroupProblem] { group(title: title).problems }
        let longest = String(repeating: "a", count: 24)
        #expect(problems(title: "  ") == [.missingTitle])
        #expect(problems(title: "a").isEmpty)
        #expect(problems(title: " \(longest) ").isEmpty)
        #expect(problems(title: longest + "a") == [.titleTooLong])
    }

    @Test func aGroupNoteIsOptionalAndHasUpToTwoHundredCharacters() {
        let longest = String(repeating: "a", count: 200)
        #expect(group(title: "CHEST").problems.isEmpty)
        #expect(group(title: "CHEST", note: longest + "\n").problems.isEmpty)
        #expect(group(title: "CHEST", note: longest + "a").problems == [.noteTooLong])
        #expect(group(title: "", note: longest + "a").problems == [.missingTitle, .noteTooLong])
    }

    /// A group with one exercise, so only its title and note can be wrong.
    private func group(title: String, note: String = "") -> TemplateDraft.Group {
        TemplateDraft.Group(
            title: title, note: note, exercises: [.init(definition: ExerciseDef(movement: "Squat"))])
    }

    // MARK: - Exercises

    @Test func exercisesGoToTheEndOfTheirGroup() {
        let squat = ExerciseDef(movement: "Squat")
        let dips = ExerciseDef(movement: "Dips")
        var draft = TemplateDraft()
        let first = draft.addGroup()
        let second = draft.addGroup()

        draft.addExercise(squat, to: second)
        draft.addExercise(dips, to: second)
        draft.addExercise(squat, to: second)
        draft.addExercise(dips, to: first)

        #expect(draft.groups[0].exercises.map(\.definition) == [dips])
        #expect(draft.groups[1].exercises.map(\.definition) == [squat, dips, squat])
        #expect(Set(draft.groups[1].exercises.map(\.id)).count == 3)
    }

    // MARK: - Goals

    @Test func aNewExerciseAimsForThreeSetsOfTenWithoutAWeight() {
        var draft = TemplateDraft()
        let group = draft.addGroup()
        draft.addExercise(ExerciseDef(movement: "Squat"), to: group)

        let goal = draft.groups[0].exercises[0].goal
        #expect(goal == TemplateDraft.Goal(sets: 3, reps: 10, weight: nil, isBodyweight: false))
        #expect(goal.text == "3 × 10, no weight yet")
        #expect(!goal.isComplete)
    }

    @Test func aGoalNeedsAWeightOrBodyweight() {
        #expect(TemplateDraft.Goal(sets: 5, reps: 5, weight: 62.5).isComplete)
        #expect(TemplateDraft.Goal(sets: 5, reps: 5, weight: 62.5).text == "5 × 5 @ 62.5 lb")
        #expect(TemplateDraft.Goal(isBodyweight: true).isComplete)
        #expect(TemplateDraft.Goal(weight: 45, isBodyweight: true).text == "3 × 10 @ BW")
    }

    @Test func settingAGoalChangesOnlyThatExercise() {
        let squat = ExerciseDef(movement: "Squat")
        var draft = TemplateDraft()
        let first = draft.addGroup()
        let second = draft.addGroup()
        draft.addExercise(squat, to: first)
        draft.addExercise(squat, to: second)
        draft.addExercise(squat, to: second)

        let goal = TemplateDraft.Goal(sets: 5, reps: 5, weight: 225)
        draft.setGoal(goal, for: draft.groups[1].exercises[0].id)

        #expect(draft.groups[0].exercises.map(\.goal) == [TemplateDraft.Goal()])
        #expect(draft.groups[1].exercises.map(\.goal) == [goal, TemplateDraft.Goal()])
    }

    // MARK: - Ready to save

    @Test func findsTheTopmostPartToFix() {
        let squat = ExerciseDef(movement: "Squat")
        var draft = TemplateDraft()
        #expect(draft.firstPartToFix(existingTitles: []) == .title)
        draft.title = "LEGS"
        #expect(draft.firstPartToFix(existingTitles: ["legs"]) == .title)
        #expect(draft.firstPartToFix(existingTitles: []) == .groups)

        let first = draft.addGroup()
        let second = draft.addGroup()
        #expect(draft.firstPartToFix(existingTitles: []) == .group(first))
        draft.groups[0].title = "QUADS"
        #expect(draft.groups[0].problems == [.noExercises])
        #expect(draft.firstPartToFix(existingTitles: []) == .group(first))

        draft.addExercise(squat, to: first)
        let exercise = draft.groups[0].exercises[0].id
        #expect(draft.firstPartToFix(existingTitles: []) == .exercise(exercise))
        draft.setGoal(.init(weight: 185), for: exercise)
        #expect(draft.firstPartToFix(existingTitles: []) == .group(second))

        draft.groups[1].title = "CALVES"
        draft.addExercise(squat, to: second)
        draft.setGoal(.init(isBodyweight: true), for: draft.groups[1].exercises[0].id)
        #expect(draft.firstPartToFix(existingTitles: []) == nil)
    }

    @Test func whatIsMissingIsNamedOnlyOnceChecked() {
        var draft = TemplateDraft()
        let id = draft.addGroup()
        #expect(draft.groups[0].message(checked: []) == nil)
        #expect(draft.groups[0].message(checked: draft.partIDs) == "Give the group a title")

        draft.groups[0].title = "LEGS"
        #expect(draft.groups[0].message(checked: draft.partIDs) == "Add at least one exercise")

        // Added after Save was tapped, so its goal isn't called missing yet.
        let checked = draft.partIDs
        draft.addExercise(ExerciseDef(movement: "Squat"), to: id)
        #expect(draft.groups[0].message(checked: checked) == nil)
        #expect(draft.groups[0].message(checked: draft.partIDs) == "Set a weight or bodyweight")

        // Too long is wrong right away.
        draft.groups[0].title = String(repeating: "a", count: 25)
        #expect(draft.groups[0].message(checked: []) == "Use 24 characters or fewer for the title")
    }

    // MARK: - Removing

    @Test func removingAnExerciseLeavesItsTwinInPlace() {
        let squat = ExerciseDef(movement: "Squat")
        var draft = TemplateDraft()
        let group = draft.addGroup()
        draft.addExercise(squat, to: group)
        draft.addExercise(squat, to: group)
        let kept = draft.groups[0].exercises[1].id

        draft.removeExercise(draft.groups[0].exercises[0].id)
        #expect(draft.groups[0].exercises.map(\.id) == [kept])
    }

    @Test func removingNeverDeletesFromTheLibrary() throws {
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))
        let squat = try store.findOrCreateExercise(movement: "Squat", variant: "")
        let dips = try store.findOrCreateExercise(movement: "Dips", variant: "")
        var draft = TemplateDraft()
        let first = draft.addGroup()
        let second = draft.addGroup()
        draft.addExercise(squat, to: first)
        draft.addExercise(dips, to: second)

        draft.removeExercise(draft.groups[0].exercises[0].id)
        draft.removeGroup(second)
        try store.save()

        #expect(draft.groups.map(\.id) == [first])
        #expect(draft.groups[0].exercises.isEmpty)
        #expect(Set(try store.exercises().map(\.movement)) == ["Squat", "Dips"])
    }

    // MARK: - Title rules

    @Test func theTitleIsTrimmedButOtherwiseKeptAsTyped() {
        #expect(TemplateDraft(title: "  CHEST and TRI \n").trimmedTitle == "CHEST and TRI")
    }

    @Test(arguments: ["", "   "])
    func aTitleIsRequired(title: String) {
        #expect(TemplateDraft(title: title).titleProblem(existingTitles: []) == .missing)
    }

    @Test func aTitleHasOneToFortyCharacters() {
        func problem(length: Int) -> TemplateDraft.TitleProblem? {
            TemplateDraft(title: String(repeating: "a", count: length)).titleProblem(existingTitles: [])
        }
        #expect(problem(length: 1) == nil)
        #expect(problem(length: 40) == nil)
        #expect(problem(length: 41) == .tooLong)
    }

    @Test func spacesAroundTheTitleDoNotCountTowardsItsLength() {
        let title = "  " + String(repeating: "a", count: 40) + "  "
        #expect(TemplateDraft(title: title).titleProblem(existingTitles: []) == nil)
    }

    @Test(arguments: ["LEGS", "legs", " Legs "])
    func aTitleInUseIsADuplicateInAnyCase(title: String) {
        #expect(TemplateDraft(title: title).titleProblem(existingTitles: ["CHEST", "LEGS"]) == .duplicate)
    }

    @Test func aTitleThatOnlyContainsAnotherIsFine() {
        #expect(TemplateDraft(title: "LEGS 2").titleProblem(existingTitles: ["LEGS"]) == nil)
    }
}
