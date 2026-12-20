import Foundation
import SwiftData
import Testing

@testable import Habits

/// Finishing a workout.
@MainActor
struct FinishWorkoutTests {
    let context: ModelContext
    let store: GymStore
    let template: WorkoutTemplate
    let session: Session
    private let start = Date(timeIntervalSince1970: 1_000_000)

    /// PUSH. CHEST (note "Slow"): Bench Press 4 × 8 @ 185, Cable Fly 3 × 12 @ 30. TRI: Dips 3 × 10 @ BW.
    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
        template = WorkoutTemplate(title: "PUSH")
        context.insert(template)
        let chest = TemplateGroup(title: "CHEST", note: "Slow", order: 0)
        let tri = TemplateGroup(title: "TRI", order: 1)
        template.groups = [chest, tri]
        chest.exercises = [
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Bench Press"), goalSets: 4, goalReps: 8, goalWeight: 185, order: 0),
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Cable Fly"), goalSets: 3, goalReps: 12, goalWeight: 30, order: 1),
        ]
        tri.exercises = [
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Dips"), goalSets: 3, goalReps: 10, isBodyweight: true, order: 0)
        ]
        try store.save()
        session = try store.startSession(from: template, at: start)
    }

    private func exercise(_ movement: String) throws -> SessionExercise {
        try #require(session.groups.flatMap(\.exercises).first { $0.exerciseDef?.movement == movement })
    }

    @Test func setsRemainingCountsOnlyGoalSetsNotLogged() throws {
        #expect(SessionDetail(session).setsRemaining == 10)
        let bench = try exercise("Bench Press")
        for minute in 1...6 {
            try store.logNextSet(on: bench, reps: 8, weight: 185, at: start.addingTimeInterval(Double(minute) * 60))
        }
        // Two extra sets on Bench Press don't count for the rest.
        #expect(SessionDetail(session).setsRemaining == 6)
    }

    @Test func finishingSetsTheTimeAndStatus() throws {
        let end = start.addingTimeInterval(52 * 60)
        try store.finish(session, at: end)
        #expect(session.status == .finished)
        #expect(session.finishedAt == end)
        #expect(try store.inProgressSession() == nil)
        #expect(try store.finishedSessions().first == session)
    }
}
