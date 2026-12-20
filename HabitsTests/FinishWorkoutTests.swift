import Foundation
import SwiftData
import Testing

@testable import Habits

/// Finishing a workout and its summary.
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

    @Test func theSummaryHasTheTotalsAndEachExerciseAgainstItsGoal() throws {
        let bench = try exercise("Bench Press")
        for (minute, weight) in [(1, 185.0), (2, 195), (3, 190), (4, 185)] {
            try store.logNextSet(on: bench, reps: 8, weight: weight, at: start.addingTimeInterval(Double(minute) * 60))
        }
        try store.logNextSet(on: try exercise("Dips"), reps: 12, weight: nil)
        try store.finish(session, at: start.addingTimeInterval(65 * 60))

        let summary = WorkoutSummary(SessionDetail(session))
        #expect(summary.duration == SessionHistory.duration(from: start, to: start.addingTimeInterval(65 * 60)))
        #expect(summary.exercisesText == "1 of 3")
        #expect(summary.totalSets == 5)
        #expect(summary.totalReps == 44)
        #expect(summary.exercises.map(\.name) == ["Bench Press", "Cable Fly", "Dips"])
        #expect(summary.exercises.map(\.totals.setsText) == ["4/4", "0/3", "1/3"])
        #expect(summary.exercises.map(\.totals.topWeightText) == ["195 lb", "–", "BW"])
    }
}
