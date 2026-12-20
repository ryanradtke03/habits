import Foundation
import SwiftData
import Testing

@testable import Habits

@MainActor
struct SetPrefillTests {
    let context: ModelContext
    let store: GymStore
    private let bench = ExerciseDef(movement: "Bench Press")
    private let start = Date(timeIntervalSince1970: 1_000_000)

    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
    }

    /// A workout with one bench press exercise: goal 4 × 8 @ 185.
    private func makeExercise(daysLater days: Double = 0, isBodyweight: Bool = false) throws -> SessionExercise {
        let session = Session(title: "PUSH", createdAt: start.addingTimeInterval(days * 86_400))
        context.insert(session)
        let group = SessionGroup(title: "CHEST", order: 0)
        session.groups = [group]
        let exercise = SessionExercise(
            exerciseDef: bench, goalSets: 4, goalReps: 8, goalWeight: 185, isBodyweight: isBodyweight, order: 0)
        group.exercises = [exercise]
        try store.save()
        return exercise
    }

    private func log(_ reps: Int, _ weight: Double?, on exercise: SessionExercise, after minutes: Double) throws {
        let began = try #require(exercise.group?.session?.createdAt)
        try store.logSet(on: exercise, reps: reps, weight: weight, at: began.addingTimeInterval(minutes * 60))
    }

    @Test func withNoHistoryItIsTheGoal() throws {
        let prefill = SetPrefill(for: try makeExercise())
        #expect(prefill.reps == 8)
        #expect(prefill.weight == 185)
        #expect(prefill.source == .goal)
        #expect(prefill.source.text == "From your goal")
    }

    @Test func theLastSetOfAnEarlierWorkoutBeatsTheGoal() throws {
        let older = try makeExercise()
        try log(5, 200, on: older, after: 5)
        let newer = try makeExercise(daysLater: 2)
        try log(7, 190, on: newer, after: 5)
        try log(6, 195, on: newer, after: 10)

        let prefill = SetPrefill(for: try makeExercise(daysLater: 4))
        #expect(prefill.reps == 6)
        #expect(prefill.weight == 195)
        #expect(prefill.source == .lastTime)
        #expect(prefill.source.text == "From last time")
    }

    @Test func thePreviousSetOfThisWorkoutBeatsEverything() throws {
        try log(6, 195, on: try makeExercise(), after: 5)
        let today = try makeExercise(daysLater: 2)
        try log(8, 185, on: today, after: 5)
        try log(7, 180, on: today, after: 10)

        let prefill = SetPrefill(for: today)
        #expect(prefill.reps == 7)
        #expect(prefill.weight == 180)
        #expect(prefill.source == .previousSet(2))
        #expect(prefill.source.text == "From set 2")
    }

    @Test func anotherExerciseDoesNotCount() throws {
        let other = try makeExercise()
        other.exerciseDef = ExerciseDef(movement: "Squat")
        try log(5, 315, on: other, after: 5)
        #expect(SetPrefill(for: try makeExercise(daysLater: 1)).source == .goal)
    }

    @Test func bodyweightExercisesHaveNoWeight() throws {
        #expect(SetPrefill(for: try makeExercise(isBodyweight: true)).weight == nil)

        try log(6, 195, on: try makeExercise(), after: 5)
        let prefill = SetPrefill(for: try makeExercise(daysLater: 1, isBodyweight: true))
        #expect(prefill.reps == 6)
        #expect(prefill.weight == nil)
    }

    @Test func aWeightedExerciseLastDoneAsBodyweightUsesTheGoalWeight() throws {
        let earlier = try makeExercise(isBodyweight: true)
        try store.logSet(on: earlier, reps: 12, weight: nil, isBodyweight: true, at: start)
        let prefill = SetPrefill(for: try makeExercise(daysLater: 1))
        #expect(prefill.reps == 12)
        #expect(prefill.weight == 185)
        #expect(prefill.source == .lastTime)
    }
}
