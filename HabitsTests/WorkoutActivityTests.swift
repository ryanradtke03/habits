import Foundation
import SwiftData
import Testing

@testable import Habits

/// Records what the controller asked the system to do.
private final class FakeActivityClient: WorkoutActivityClient {
    enum Call: Equatable {
        case start(WorkoutActivitySnapshot)
        case update(WorkoutActivityAttributes.ContentState)
        case end
    }

    var calls: [Call] = []
    var alreadyRunning: WorkoutActivitySnapshot?
    var refusesStart = false

    func running() -> WorkoutActivitySnapshot? { alreadyRunning }

    func start(_ snapshot: WorkoutActivitySnapshot) -> Bool {
        calls.append(.start(snapshot))
        return !refusesStart
    }

    func update(_ state: WorkoutActivityAttributes.ContentState) { calls.append(.update(state)) }
    func end() { calls.append(.end) }
}

/// L1: the Live Activity follows the workout in progress.
@MainActor
struct WorkoutActivityTests {
    private let start = Date(timeIntervalSince1970: 1_000_000)
    private static let fixedID = UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID()

    private func snapshot(_ id: UUID = Self.fixedID, done: Int = 0, planned: Int = 6)
        -> WorkoutActivitySnapshot
    {
        WorkoutActivitySnapshot(
            attributes: .init(sessionID: id, title: "PUSH", startedAt: start),
            state: .init(setsDone: done, setsPlanned: planned))
    }

    // MARK: - Controller

    @Test func startsWhenAWorkoutAppears() {
        let client = FakeActivityClient()
        WorkoutActivityController(client: client).sync(to: snapshot())
        #expect(client.calls == [.start(snapshot())])
    }

    @Test func updatesOnlyWhenTheNumbersChange() {
        let client = FakeActivityClient()
        let controller = WorkoutActivityController(client: client)
        controller.sync(to: snapshot())
        controller.sync(to: snapshot(done: 1))
        controller.sync(to: snapshot(done: 1))
        #expect(client.calls == [.start(snapshot()), .update(.init(setsDone: 1, setsPlanned: 6))])
    }

    @Test func endsWhenNoWorkoutIsInProgress() {
        let client = FakeActivityClient()
        let controller = WorkoutActivityController(client: client)
        controller.sync(to: snapshot())
        controller.sync(to: nil)
        controller.sync(to: nil)
        #expect(client.calls == [.start(snapshot()), .end])
    }

    @Test func aDifferentWorkoutReplacesTheActivity() {
        let client = FakeActivityClient()
        let controller = WorkoutActivityController(client: client)
        let other = snapshot(UUID())
        controller.sync(to: snapshot())
        controller.sync(to: other)
        #expect(client.calls == [.start(snapshot()), .end, .start(other)])
    }

    @Test func adoptsTheActivityLeftFromAnEarlierLaunch() {
        let client = FakeActivityClient()
        client.alreadyRunning = snapshot(done: 2)
        let controller = WorkoutActivityController(client: client)
        controller.sync(to: snapshot(done: 2))
        #expect(client.calls.isEmpty)
        controller.sync(to: nil)
        #expect(client.calls == [.end])
    }

    @Test func triesAgainAfterTheSystemRefuses() {
        let client = FakeActivityClient()
        client.refusesStart = true
        let controller = WorkoutActivityController(client: client)
        controller.sync(to: snapshot())
        controller.sync(to: snapshot())
        #expect(client.calls == [.start(snapshot()), .start(snapshot())])
    }

    // MARK: - Progress ring (L2)

    @Test func progressIsSetsDoneOutOfSetsPlanned() {
        #expect(WorkoutActivityAttributes.ContentState(setsDone: 3, setsPlanned: 12).progress == 0.25)
        #expect(WorkoutActivityAttributes.ContentState(setsDone: 0, setsPlanned: 12).progress == 0)
    }

    @Test func progressStopsAtFullAndHandlesNothingPlanned() {
        #expect(WorkoutActivityAttributes.ContentState(setsDone: 15, setsPlanned: 12).progress == 1)
        #expect(WorkoutActivityAttributes.ContentState(setsDone: 2, setsPlanned: 0).progress == 0)
    }

    // MARK: - GymStore

    private func makeStore() throws -> (GymStore, FakeActivityClient, WorkoutTemplate) {
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))
        let template = WorkoutTemplate(title: "PUSH")
        store.context.insert(template)
        let group = TemplateGroup(title: "CHEST", order: 0)
        template.groups = [group]
        group.exercises = [
            TemplateExercise(exerciseDef: ExerciseDef(movement: "Bench"), goalSets: 4, goalReps: 8, order: 0),
            TemplateExercise(exerciseDef: ExerciseDef(movement: "Fly"), goalSets: 3, goalReps: 12, order: 1),
        ]
        try store.save()
        let client = FakeActivityClient()
        store.liveActivity = WorkoutActivityController(client: client)
        return (store, client, template)
    }

    @Test func followsAWorkoutFromStartToFinish() throws {
        let (store, client, template) = try makeStore()
        let session = try store.startSession(from: template, at: start)
        let exercise = try #require(session.orderedGroups.first?.exercises.first)
        try store.logNextSet(on: exercise, reps: 8, weight: 100)
        try store.setNote("Felt good", on: session)
        try store.finish(session)

        #expect(client.calls.count == 3)
        guard case .start(let started) = client.calls.first, case .update(let updated) = client.calls[1] else {
            Issue.record("Expected start then update, got \(client.calls)")
            return
        }
        #expect(started.attributes == .init(sessionID: session.uuid, title: "PUSH", startedAt: start))
        #expect(started.state.setsDone == 0 && started.state.setsPlanned == 7)
        #expect(updated.setsDone == 1 && updated.setsPlanned == 7)
        #expect(client.calls.last == .end)
    }

    @Test func endsWhenTheWorkoutIsDiscarded() throws {
        let (store, client, template) = try makeStore()
        try store.discard(try store.startSession(from: template))
        #expect(client.calls.last == .end)
    }

    @Test func endsWhenTheWorkoutIsDeleted() throws {
        let (store, client, template) = try makeStore()
        try store.delete(try store.startSession(from: template))
        #expect(client.calls.last == .end)
    }

    @Test func endsWhenAnAbandonedWorkoutIsFinished() throws {
        let (store, client, template) = try makeStore()
        try store.finishAbandoned(try store.startSession(from: template))
        #expect(client.calls.last == .end)
    }

    // MARK: - Next set and Log Set (L3)

    @Test func nextSetIsTheFirstExerciseShortOfItsGoal() throws {
        let (store, _, template) = try makeStore()
        let session = try store.startSession(from: template, at: start)
        let bench = try #require(session.orderedGroups.first?.orderedExercises.first)
        #expect(WorkoutActivitySnapshot(session: session).state.next?.exerciseID == bench.uuid)
        #expect(WorkoutActivitySnapshot(session: session).state.next?.detail == "Set 1 of 4 · 8 reps")

        for _ in 1...4 { try store.logNextSet(on: bench, reps: 8, weight: 135) }
        let next = try #require(WorkoutActivitySnapshot(session: session).state.next)
        #expect(next.exerciseName == "Fly")
        #expect(next.detail == "Set 1 of 3 · 12 reps")
    }

    @Test func nextSetUsesThePrefillAndIsNilWhenAllDone() throws {
        let (store, _, template) = try makeStore()
        let session = try store.startSession(from: template, at: start)
        let exercises = session.orderedGroups.flatMap(\.orderedExercises)
        try store.logNextSet(on: exercises[0], reps: 6, weight: 185)
        let next = try #require(WorkoutActivitySnapshot(session: session).state.next)
        #expect(next.reps == 6 && next.weight == 185)
        #expect(next.detail == "Set 2 of 4 · 6 reps × 185 lb")

        for exercise in exercises {
            while exercise.sets.count < exercise.goalSets { try store.logNextSet(on: exercise, reps: 8, weight: 50) }
        }
        #expect(WorkoutActivitySnapshot(session: session).state.next == nil)
    }

    @Test func logSetFromTheActivityLogsOnThatExercise() throws {
        let (store, client, template) = try makeStore()
        let session = try store.startSession(from: template, at: start)
        let fly = try #require(session.orderedGroups.first?.orderedExercises.last)
        try store.logPlannedSet(session: session.uuid, exercise: fly.uuid, reps: 12, weight: 30)
        #expect(fly.sets.count == 1 && fly.sets.first?.weight == 30)
        #expect(client.calls.count == 2)

        try store.finish(session)
        try store.logPlannedSet(session: session.uuid, exercise: fly.uuid, reps: 12, weight: 30)
        #expect(fly.sets.count == 1)
    }

    @Test func sessionLinkMatchesTheAppsDeepLink() {
        let attributes = WorkoutActivityAttributes(sessionID: UUID(), title: "PUSH", startedAt: start)
        #expect(attributes.sessionURL == DeepLink.url(forSession: attributes.sessionID))
    }
}
