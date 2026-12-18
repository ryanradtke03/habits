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
        let never = WorkoutTemplate(title: "C")
        [never, old, recent].forEach(context.insert)
        try context.save()

        #expect(try store.templates().map(\.title) == ["B", "A", "C"])
    }
}
