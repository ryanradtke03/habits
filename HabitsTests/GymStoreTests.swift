import Foundation
import Observation
import SwiftData
import Testing

@testable import Habits

struct GymStoreTests {
    let context: ModelContext
    let store: GymStore

    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
    }

    private func makeTemplate() -> WorkoutTemplate {
        let template = WorkoutTemplate(title: "LEGS")
        let group = TemplateGroup(title: "Main", order: 0)
        group.exercises.append(
            TemplateExercise(exerciseDef: ExerciseDef(movement: "Squat"), goalSets: 5, goalReps: 5, goalWeight: 225, order: 0)
        )
        template.groups.append(group)
        context.insert(template)
        return template
    }

    @Test func startSessionMarksTemplateUsedAndIsInProgress() throws {
        let template = makeTemplate()
        let start = Date(timeIntervalSince1970: 1_000_000)

        let session = try store.startSession(from: template, at: start)

        #expect(session.status == .inProgress)
        #expect(session.title == "LEGS")
        #expect(session.template === template)
        #expect(template.lastUsedAt == start)
        #expect(try store.inProgressSession() === session)
    }

    @Test func startSessionCopiesGroupsAndGoalsWithoutSets() throws {
        let bench = ExerciseDef(movement: "Bench Press", variant: "Incline")
        let dips = ExerciseDef(movement: "Dips")
        let template = WorkoutTemplate(title: "PUSH")
        let chest = TemplateGroup(title: "Chest", note: "Superset", order: 0)
        let arms = TemplateGroup(title: "Arms", order: 1)
        // Added out of order, because SwiftData does not keep array order.
        template.groups = [arms, chest]
        context.insert(template)
        chest.exercises.append(
            TemplateExercise(exerciseDef: dips, goalSets: 3, goalReps: 10, isBodyweight: true, order: 1))
        chest.exercises.append(
            TemplateExercise(exerciseDef: bench, goalSets: 4, goalReps: 8, goalWeight: 62.5, order: 0))

        let session = try store.startSession(from: template)

        let groups = session.orderedGroups
        #expect(groups.map(\.title) == ["Chest", "Arms"])
        #expect(groups.map(\.note) == ["Superset", ""])
        #expect(groups.map(\.order) == [0, 1])
        let exercises = try #require(groups.first).orderedExercises
        #expect(exercises.map(\.exerciseDef) == [bench, dips])
        #expect(exercises.map(\.goalSets) == [4, 3])
        #expect(exercises.map(\.goalReps) == [8, 10])
        #expect(exercises.map(\.goalWeight) == [62.5, nil])
        #expect(exercises.map(\.isBodyweight) == [false, true])
        #expect(exercises.map(\.order) == [0, 1])
        #expect(session.setsLogged == 0)
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 0)
    }

    @Test func logSetAppendsToExercise() throws {
        let session = try store.startSession(from: makeTemplate())
        let exercise = try #require(session.orderedGroups.first?.orderedExercises.first)

        try store.logSet(on: exercise, reps: 5, weight: 225)
        try store.logSet(on: exercise, reps: 4, weight: 225, note: "grindy")

        #expect(exercise.orderedSets.map(\.reps) == [5, 4])
        #expect(exercise.orderedSets.last?.note == "grindy")
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 2)
    }

    @Test func finishMovesSessionToHistory() throws {
        let session = try store.startSession(from: makeTemplate())
        let end = Date(timeIntervalSince1970: 2_000_000)

        try store.finish(session, at: end)
        try store.finish(session, at: end.addingTimeInterval(60))

        #expect(session.status == .finished)
        #expect(session.finishedAt == end)
        #expect(try store.inProgressSession() == nil)
        #expect(try store.finishedSessions().count == 1)
    }

    @Test func onlyOneWorkoutCanBeInProgress() throws {
        let template = makeTemplate()
        let first = try store.startSession(from: template)

        #expect(throws: GymStoreError.workoutInProgress) {
            try store.startSession(from: template)
        }
        #expect(try store.sessionCount() == 1)

        try store.finish(first)
        let second = try store.startSession(from: template)
        #expect(try store.inProgressSession() === second)
    }

    @Test func setsLoggedCountsEveryExercise() throws {
        let session = try store.startSession(from: makeTemplate())
        #expect(session.setsLogged == 0)

        let group = SessionGroup(title: "Accessories", order: 1)
        session.groups.append(group)
        group.exercises.append(SessionExercise(exerciseDef: nil, goalSets: 3, goalReps: 12, order: 0))
        for exercise in session.orderedGroups.flatMap(\.orderedExercises) {
            try store.logSet(on: exercise, reps: 5, weight: 100)
        }

        #expect(session.setsLogged == 2)
    }

    @Test func sessionCountIncludesUnfinishedWorkouts() throws {
        #expect(try store.sessionCount() == 0)

        let session = try store.startSession(from: makeTemplate())
        #expect(try store.sessionCount() == 1)

        try store.finish(session)
        #expect(try store.sessionCount() == 1)
    }

    @Test func savingRefreshesViewsThatRanAQuery() throws {
        nonisolated(unsafe) var refreshed = false
        withObservationTracking {
            _ = try? store.inProgressSession()
        } onChange: {
            refreshed = true
        }

        try store.startSession(from: makeTemplate())

        #expect(refreshed)
    }

    @Test func templatesSortByMostRecentlyUsed() throws {
        let old = WorkoutTemplate(title: "A", lastUsedAt: Date(timeIntervalSince1970: 1))
        let recent = WorkoutTemplate(title: "B", lastUsedAt: Date(timeIntervalSince1970: 2))
        // Never used, so they count from when they were made.
        let new = WorkoutTemplate(title: "C", createdAt: Date(timeIntervalSince1970: 3))
        let forgotten = WorkoutTemplate(title: "D", createdAt: Date(timeIntervalSince1970: 0))
        [forgotten, new, old, recent].forEach(context.insert)
        try context.save()

        #expect(try store.templates().map(\.title) == ["C", "B", "A", "D"])
    }

    // MARK: - Creating a template

    /// PUSH: CHEST (Bench at 135 lb, Dips at BW), then TRI (Bench again at 95 lb).
    private func makeDraft() throws -> TemplateDraft {
        let bench = try store.findOrCreateExercise(movement: "Bench Press", variant: nil)
        let dips = try store.findOrCreateExercise(movement: "Dips", variant: nil)
        var draft = TemplateDraft(title: " PUSH ")
        let chest = draft.addGroup()
        draft.addExercise(bench, to: chest)
        draft.addExercise(dips, to: chest)
        let tri = draft.addGroup()
        draft.addExercise(bench, to: tri)
        draft.groups[0].title = " CHEST"
        draft.groups[0].note = "Superset \n"
        draft.groups[0].exercises[0].goal = .init(sets: 4, reps: 8, weight: 135)
        draft.groups[0].exercises[1].goal = .init(sets: 3, reps: 12, weight: 45, isBodyweight: true)
        draft.groups[1].title = "TRI"
        draft.groups[1].exercises[0].goal = .init(weight: 95)
        return draft
    }

    @Test func createsATemplateWithEverythingInOrder() throws {
        let used = WorkoutTemplate(title: "LEGS", lastUsedAt: .now.addingTimeInterval(-60))
        context.insert(used)
        try context.save()

        try store.createTemplate(from: makeDraft())

        // A second context sees only what was really saved.
        let saved = try ModelContext(context.container).fetch(FetchDescriptor<WorkoutTemplate>())
        let template = try #require(saved.first { $0.title == "PUSH" })
        #expect(template.orderedGroups.map(\.title) == ["CHEST", "TRI"])
        #expect(template.orderedGroups.map(\.note) == ["Superset", ""])
        let chest = template.orderedGroups[0].orderedExercises
        #expect(chest.map { $0.exerciseDef?.movement } == ["Bench Press", "Dips"])
        #expect(chest.map(\.goalSets) == [4, 3])
        #expect(chest.map(\.goalReps) == [8, 12])
        #expect(chest.map(\.goalWeight) == [135, nil])
        #expect(chest.map(\.isBodyweight) == [false, true])
        #expect(template.orderedGroups[1].orderedExercises.map(\.goalWeight) == [95])

        #expect(try store.templates().map(\.title) == ["PUSH", "LEGS"])
        #expect(try store.exercises().count == 2)
    }

    @Test func refusesAnIncompleteOrDuplicateTemplate() throws {
        var draft = try makeDraft()
        draft.groups[1].exercises[0].goal.weight = nil
        #expect(throws: GymStoreError.incompleteTemplate) { try store.createTemplate(from: draft) }
        #expect(try store.templates().isEmpty)

        try store.createTemplate(from: makeDraft())
        #expect(throws: GymStoreError.incompleteTemplate) { try store.createTemplate(from: makeDraft()) }
        #expect(try store.templates().count == 1)
    }

    @Test func aDraftOfASavedTemplateHasEverythingInOrder() throws {
        let draft = TemplateDraft(try store.createTemplate(from: makeDraft()))

        #expect(draft.title == "PUSH")
        #expect(draft.groups.map(\.title) == ["CHEST", "TRI"])
        #expect(draft.groups.map(\.note) == ["Superset", ""])
        #expect(draft.groups[0].exercises.map(\.definition.movement) == ["Bench Press", "Dips"])
        #expect(draft.groups[0].exercises.map(\.goal.text) == ["4 × 8 @ 135 lb", "3 × 12 @ BW"])
        #expect(draft.firstPartToFix(existingTitles: []) == nil)
    }

    @Test func editingATemplateChangesOnlyFutureWorkouts() throws {
        let template = try store.createTemplate(from: makeDraft())
        let past = try store.startSession(from: template)
        try store.logSet(on: past.orderedGroups[0].orderedExercises[0], reps: 8, weight: 135)
        try store.finish(past)

        // Bench goes up and below dips, TRI goes away and BACK comes in, under a new name.
        var draft = TemplateDraft(template)
        draft.title = "PUSH and PULL"
        draft.groups[0].exercises[0].goal.weight = 145
        draft.groups[0].exercises.swapAt(0, 1)
        draft.removeGroup(draft.groups[1].id)
        let back = draft.addGroup()
        draft.groups[1].title = "BACK"
        draft.addExercise(try store.findOrCreateExercise(movement: "Row", variant: nil), to: back)
        draft.groups[1].exercises[0].goal.weight = 95
        try store.update(template, to: draft)

        // A second context sees only what was really saved, with nothing left behind.
        let fresh = ModelContext(context.container)
        #expect(try fresh.fetchCount(FetchDescriptor<WorkoutTemplate>()) == 1)
        #expect(try fresh.fetchCount(FetchDescriptor<TemplateGroup>()) == 2)
        #expect(try fresh.fetchCount(FetchDescriptor<TemplateExercise>()) == 3)
        let saved = try #require(try fresh.fetch(FetchDescriptor<WorkoutTemplate>()).first)
        #expect(saved.title == "PUSH and PULL")
        #expect(saved.orderedGroups.map(\.title) == ["CHEST", "BACK"])
        #expect(saved.orderedGroups[0].orderedExercises.map(\.goalWeight) == [nil, 145])

        let kept = try #require(try fresh.fetch(FetchDescriptor<Session>()).first)
        #expect(kept.title == "PUSH")
        #expect(kept.orderedGroups.map(\.title) == ["CHEST", "TRI"])
        #expect(kept.orderedGroups[0].orderedExercises.map(\.goalWeight) == [135, nil])
        #expect(kept.orderedGroups[0].orderedExercises[0].sets.count == 1)
        #expect(kept.template?.title == "PUSH and PULL")

        let next = try store.startSession(from: template)
        #expect(next.title == "PUSH and PULL")
        #expect(next.orderedGroups.map(\.title) == ["CHEST", "BACK"])
    }

    @Test func deletingATemplateKeepsItsWorkouts() throws {
        let template = try store.createTemplate(from: makeDraft())
        let past = try store.startSession(from: template)
        try store.logSet(on: past.orderedGroups[0].orderedExercises[0], reps: 8, weight: 135)
        try store.finish(past)
        // One still in progress is kept too.
        try store.startSession(from: template)

        try store.delete(template)

        #expect(try store.templates().isEmpty)
        let fresh = ModelContext(context.container)
        #expect(try fresh.fetchCount(FetchDescriptor<TemplateGroup>()) == 0)
        #expect(try fresh.fetchCount(FetchDescriptor<TemplateExercise>()) == 0)
        #expect(try fresh.fetchCount(FetchDescriptor<ExerciseDef>()) == 2)
        let sessions = try fresh.fetch(FetchDescriptor<Session>())
        #expect(sessions.map(\.title) == ["PUSH", "PUSH"])
        #expect(sessions.allSatisfy { $0.template == nil && $0.groups.count == 2 })
        #expect(try fresh.fetchCount(FetchDescriptor<SetEntry>()) == 1)

        // Its name is free again.
        try store.createTemplate(from: makeDraft())
    }

    @Test func anEditedTemplateKeepsItsOwnNameButNotAnothers() throws {
        let template = try store.createTemplate(from: makeDraft())
        context.insert(WorkoutTemplate(title: "LEGS"))
        try store.save()

        var draft = TemplateDraft(template)
        draft.title = "Push"
        try store.update(template, to: draft)
        #expect(template.title == "Push")

        draft.title = "legs"
        #expect(throws: GymStoreError.incompleteTemplate) { try store.update(template, to: draft) }
        #expect(template.title == "Push")
        #expect(template.groups.count == 2)
    }

    @Test func exercisesAreMostRecentlyUsedFirstThenByName() throws {
        func use(_ exercise: ExerciseDef, at date: Date) {
            let session = Session(title: "Workout", createdAt: date, status: .finished)
            let group = SessionGroup(title: "Main", order: 0)
            context.insert(session)
            session.groups.append(group)
            group.exercises.append(SessionExercise(exerciseDef: exercise, goalSets: 3, goalReps: 10, order: 0))
        }
        let squat = ExerciseDef(movement: "Squat")
        let dips = ExerciseDef(movement: "Dips")
        let unused = [ExerciseDef(movement: "Row"), ExerciseDef(movement: "Curl", variant: "Hammer")]
        for exercise in [squat, dips] + unused { context.insert(exercise) }
        use(squat, at: Date(timeIntervalSince1970: 1_000))
        use(dips, at: Date(timeIntervalSince1970: 2_000))
        try store.save()
        #expect(try store.exercises().map(\.listName) == ["Dips", "Squat", "Curl – Hammer", "Row"])

        use(squat, at: Date(timeIntervalSince1970: 3_000))
        try store.save()
        #expect(try store.exercises().map(\.listName) == ["Squat", "Dips", "Curl – Hammer", "Row"])
    }

    @Test func aNewExerciseIsTrimmedAndSaved() throws {
        let incline = try store.findOrCreateExercise(movement: " Bench Press ", variant: " Incline ")
        let plain = try store.findOrCreateExercise(movement: "Bench Press", variant: "  ")

        #expect(incline.movement == "Bench Press")
        #expect(incline.variant == "Incline")
        #expect(plain.variant == nil)
        #expect(!context.hasChanges)
        #expect(try store.exercises().map(\.listName) == ["Bench Press", "Bench Press – Incline"])
    }

    @Test func theSameMovementAndVariantReusesTheExercise() throws {
        let incline = try store.findOrCreateExercise(movement: "Bench Press", variant: "Incline")
        let plain = try store.findOrCreateExercise(movement: "Bench Press", variant: nil)

        #expect(try store.findOrCreateExercise(movement: "bench press ", variant: "INCLINE") === incline)
        #expect(try store.findOrCreateExercise(movement: "BENCH PRESS", variant: "") === plain)
        #expect(incline.listName == "Bench Press – Incline")
        #expect(try store.exercises().count == 2)
        #expect(try store.exercise(movement: "Bench Press", variant: "Decline") == nil)
    }
}
