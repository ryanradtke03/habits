import Foundation
import SwiftData
import Testing

@testable import Habits

/// Nothing done during a workout is lost: every change is on disk as soon as it is made, so
/// the app can be killed at any moment.
@MainActor
struct SessionSafetyTests {
    let url = URL.temporaryDirectory.appending(path: "safety-\(UUID().uuidString).store")

    /// The store as a relaunched app sees it: a new container on the same file.
    private func reopen() throws -> GymStore {
        GymStore(context: ModelContext(try AppModelContainer.onDisk(at: url)))
    }

    @Test func everyChangeDuringAWorkoutIsOnDiskAtOnce() throws {
        let store = GymStore(context: ModelContext(try AppModelContainer.onDisk(at: url)))
        let template = WorkoutTemplate(title: "PUSH")
        let chest = TemplateGroup(title: "CHEST", order: 0)
        template.groups = [chest]
        chest.exercises = [
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Bench Press"), goalSets: 4, goalReps: 8, goalWeight: 185, order: 0),
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Cable Fly"), goalSets: 3, goalReps: 12, goalWeight: 30, order: 1),
        ]
        store.context.insert(template)
        try store.save()

        let session = try store.startSession(from: template)
        #expect(try reopen().inProgressSession()?.uuid == session.uuid)

        let bench = try #require(session.groups.first?.orderedExercises.first)
        let first = try store.logNextSet(on: bench, reps: 8, weight: 185, note: "Easy")
        let second = try store.logNextSet(on: bench, reps: 6, weight: 185)
        try store.update(first, reps: 7, weight: 190)
        try store.delete(second)
        try store.setNote("Belt on", on: bench)
        try store.setNote("Slow", on: try #require(bench.group))
        try store.setNote("Good sleep", on: session)
        let squat = try store.findOrCreateExercise(movement: "Squat", variant: nil)
        try store.addExercise(squat, goal: TemplateDraft.Goal(weight: 225), toNewGroup: "LEGS", in: session)
        var draft = TemplateDraft(session)
        draft.removeExercise(try #require(draft.groups[0].exercises.last?.id))
        try store.updatePlan(of: session, to: draft)

        let reopened = try #require(try reopen().inProgressSession())
        let detail = SessionDetail(reopened)
        #expect(detail.note == "Good sleep")
        #expect(detail.groups.map(\.title) == ["CHEST", "LEGS"])
        #expect(detail.groups.map(\.note) == ["Slow", ""])
        #expect(detail.groups.map { $0.exercises.map(\.name) } == [["Bench Press"], ["Squat"]])
        let loggedBench = try #require(detail.groups.first?.exercises.first)
        #expect(loggedBench.note == "Belt on")
        #expect(loggedBench.sets.map(\.text) == ["7 × 190 lb"])
        #expect(loggedBench.sets.map(\.note) == ["Easy"])

        try store.finish(session)
        #expect(try reopen().inProgressSession() == nil)
    }
}
