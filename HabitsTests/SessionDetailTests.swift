import Foundation
import SwiftData
import Testing

@testable import Habits

@MainActor
struct SessionDetailTests {
    let context: ModelContext
    let store: GymStore

    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
    }

    private let start = Date(timeIntervalSince1970: 1_000_000)

    /// Two groups and three exercises, inserted out of order.
    private func makeSession() throws -> Session {
        let session = Session(
            title: "LEGS", createdAt: start, finishedAt: start.addingTimeInterval(3_600), status: .finished,
            note: "Felt strong")
        context.insert(session)
        let accessories = SessionGroup(title: "Accessories", order: 1)
        let main = SessionGroup(title: "Main", note: "Superset", order: 0)
        session.groups = [accessories, main]
        let press = SessionExercise(exerciseDef: nil, goalSets: 3, goalReps: 12, order: 0)
        accessories.exercises = [press]
        let dips = SessionExercise(
            exerciseDef: ExerciseDef(movement: "Dips"), goalSets: 3, goalReps: 10, isBodyweight: true, order: 1)
        let squat = SessionExercise(
            exerciseDef: ExerciseDef(movement: "Squat", variant: "Front"), goalSets: 5, goalReps: 5, goalWeight: 225,
            note: "Belt on", order: 0)
        main.exercises = [dips, squat]
        squat.sets = [
            SetEntry(reps: 4, weight: 225, loggedAt: start.addingTimeInterval(300), note: "Grindy"),
            SetEntry(reps: 5, weight: 222.5, loggedAt: start.addingTimeInterval(120)),
        ]
        dips.sets = [SetEntry(reps: 10, isBodyweight: true, loggedAt: start.addingTimeInterval(500))]
        try store.save()
        return session
    }

    @Test func copiesGroupsExercisesAndSetsInOrderWithTheirNotes() throws {
        let detail = SessionDetail(try makeSession())

        #expect(detail.title == "LEGS")
        #expect(detail.note == "Felt strong")
        #expect(detail.startedAt == start)
        #expect(detail.groups.map(\.title) == ["Main", "Accessories"])
        #expect(detail.groups.map(\.note) == ["Superset", ""])
        #expect(detail.groups[0].exercises.map(\.name) == ["Squat (Front)", "Dips"])
        #expect(detail.groups[0].exercises[0].note == "Belt on")
        #expect(detail.groups[0].exercises[0].sets.map(\.reps) == [5, 4])
        #expect(detail.groups[0].exercises[0].sets.map(\.note) == ["", "Grindy"])
    }

    @Test func anExerciseWhoseLibraryEntryIsGoneStillHasAName() throws {
        let detail = SessionDetail(try makeSession())
        #expect(detail.groups[1].exercises[0].name == "Deleted exercise")
    }

    @Test func goalsShowWeightBodyweightOrNeither() throws {
        let detail = SessionDetail(try makeSession())
        let goals = detail.groups.flatMap(\.exercises).map(\.goalText)
        #expect(goals == ["Goal 5 × 5 · 225 lb", "Goal 3 × 10 · BW", "Goal 3 × 12"])
    }

    @Test func setsShowRepsAndWeight() throws {
        let detail = SessionDetail(try makeSession())
        var set = detail.groups[0].exercises[0].sets[0]
        #expect(set.text == "5 × 222.5 lb")
        #expect(set.accessibilityLabel(number: 1).hasPrefix("Set 1, 5 reps at 222.5 pounds, "))

        set.weight = nil
        #expect(set.text == "5 reps")
        set.reps = 1
        #expect(set.text == "1 rep")

        let bodyweight = detail.groups[0].exercises[1].sets[0]
        #expect(bodyweight.text == "10 × BW")
        #expect(bodyweight.accessibilityLabel(number: 2).hasPrefix("Set 2, 10 reps, bodyweight, "))
    }

    @Test func totalsCountSetsRepsAndTheHeaviestSet() throws {
        let exercise = SessionDetail(try makeSession()).groups[0].exercises[0]
        let totals = ExerciseTotals(exercise)
        #expect(totals.setsDone == 2)
        #expect(totals.goalSets == 5)
        #expect(totals.setsText == "2/5")
        #expect(totals.totalReps == 9)
        #expect(totals.topWeight == 225)
        #expect(totals.topWeightText == "225 lb")
        #expect(totals.accessibilityLabel == "2 of 5 sets, 9 total reps, top weight 225 pounds")
    }

    @Test func progressCountsSetsAgainstTheGoal() throws {
        var exercise = SessionDetail(try makeSession()).groups[0].exercises[1]
        #expect(ExerciseTotals(exercise).progressText == "1 of 3 sets")
        #expect(!ExerciseTotals(exercise).isGoalMet)

        exercise.sets += Array(repeating: exercise.sets[0], count: 3)
        #expect(ExerciseTotals(exercise).progressText == "4 of 3 sets")
        #expect(ExerciseTotals(exercise).isGoalMet)
    }

    @Test func startTextHasTheDayAndTime() throws {
        let text = SessionDetail(try makeSession()).startText
        #expect(text.hasSuffix(" · " + start.formatted(date: .omitted, time: .shortened)))
        #expect(text.contains(start.formatted(.dateTime.weekday(.abbreviated))))
    }

    @Test func totalsForBodyweightAndEmptyExercises() throws {
        let detail = SessionDetail(try makeSession())

        let bodyweight = ExerciseTotals(detail.groups[0].exercises[1])
        #expect(bodyweight.topWeight == nil)
        #expect(bodyweight.topWeightText == "BW")
        #expect(bodyweight.totalReps == 10)

        let empty = ExerciseTotals(detail.groups[1].exercises[0])
        #expect(empty.setsText == "0/3")
        #expect(empty.totalReps == 0)
        #expect(empty.topWeightText == "–")
        #expect(empty.accessibilityLabel == "0 of 3 sets, 0 total reps")
    }

    // MARK: - Editing

    @Test func savingAnEditChangesSetsAndNotes() throws {
        let session = try makeSession()
        var edited = SessionDetail(session)
        edited.note = "  Tired \n"
        edited.groups[0].note = "Straight sets"
        edited.groups[0].exercises[0].note = "No belt"
        edited.groups[0].exercises[0].sets[0].reps = 6
        edited.groups[0].exercises[0].sets[0].weight = 230
        edited.groups[0].exercises[0].sets[0].note = "Typo fixed"

        try store.update(session, to: edited)

        let saved = SessionDetail(try #require(try store.session(id: session.uuid)))
        #expect(saved.note == "Tired")
        #expect(saved.groups[0].note == "Straight sets")
        let squat = saved.groups[0].exercises[0]
        #expect(squat.note == "No belt")
        #expect(squat.sets.map(\.reps) == [6, 4])
        #expect(squat.sets.map(\.weight) == [230, 225])
        #expect(squat.sets[0].note == "Typo fixed")
        #expect(saved.groups[1] == edited.groups[1])
        #expect(!context.hasChanges)
    }

    @Test func savingAnEditDeletesRemovedSets() throws {
        let session = try makeSession()
        var edited = SessionDetail(session)
        edited.groups[0].exercises[0].sets.remove(at: 0)

        try store.update(session, to: edited)

        #expect(SessionDetail(session).groups[0].exercises[0].sets.map(\.reps) == [4])
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 2)
    }

    @Test func editingACopyChangesNothingUntilItIsSaved() throws {
        let session = try makeSession()
        let before = SessionDetail(session)
        var edited = before
        edited.note = "Changed"
        edited.groups[0].exercises[0].sets.removeAll()

        #expect(edited != before)
        #expect(SessionDetail(session) == before)
        #expect(!context.hasChanges)
    }

    @Test func editsNeverChangeTheTemplate() throws {
        let template = WorkoutTemplate(title: "LEGS")
        let group = TemplateGroup(title: "Main", note: "Superset", order: 0)
        template.groups.append(group)
        group.exercises.append(
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Squat"), goalSets: 5, goalReps: 5, goalWeight: 225, order: 0))
        context.insert(template)
        let session = try store.startSession(from: template)
        let exercise = try #require(session.orderedGroups.first?.orderedExercises.first)
        try store.logSet(on: exercise, reps: 5, weight: 225)
        try store.finish(session)

        var edited = SessionDetail(session)
        edited.groups[0].note = "Changed"
        edited.groups[0].exercises[0].note = "Changed"
        edited.groups[0].exercises[0].sets[0].reps = 1
        edited.groups[0].exercises[0].sets[0].weight = 45
        try store.update(session, to: edited)

        #expect(template.orderedGroups.map(\.note) == ["Superset"])
        let goal = try #require(template.orderedGroups.first?.orderedExercises.first)
        #expect(goal.goalSets == 5)
        #expect(goal.goalReps == 5)
        #expect(goal.goalWeight == 225)
    }

    @Test func steppingTheWeightDownToZeroMeansNoWeight() throws {
        var set = SessionDetail(try makeSession()).groups[0].exercises[0].sets[0]
        set.weightOrZero = 0
        #expect(set.weight == nil)
        #expect(set.weightOrZero == 0)
        set.weightOrZero = 45
        #expect(set.weight == 45)
    }

    // MARK: - Deleting

    @Test func deletingASessionRemovesItsContentsAndKeepsTheRest() throws {
        let session = try makeSession()
        let template = WorkoutTemplate(title: "LEGS")
        context.insert(template)
        session.template = template
        let other = Session(title: "PUSH", createdAt: start, finishedAt: start, status: .finished)
        context.insert(other)
        try store.save()

        try store.delete(session)

        #expect(try store.finishedSessions().map(\.title) == ["PUSH"])
        #expect(try context.fetchCount(FetchDescriptor<SessionGroup>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<SessionExercise>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 0)
        #expect(try store.templates().map(\.title) == ["LEGS"])
        #expect(try context.fetchCount(FetchDescriptor<ExerciseDef>()) == 2)
        #expect(!context.hasChanges)
    }

    @Test func deletingTheOnlyWorkoutOfAWeekRemovesItsHeading() throws {
        let now = Date.now
        let lastYear = now.addingTimeInterval(-400 * 86_400)
        for date in [now, lastYear] {
            context.insert(Session(title: "LEGS", createdAt: date, finishedAt: date, status: .finished))
        }
        try store.save()
        #expect(SessionHistory.sections(for: try store.finishedSessions(), now: now).count == 2)

        try store.delete(try #require(try store.finishedSessions().first))

        let sections = SessionHistory.sections(for: try store.finishedSessions(), now: now)
        #expect(sections.count == 1)
        #expect(sections.first?.title != "This Week")
    }
}
