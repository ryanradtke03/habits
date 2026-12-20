import Foundation
import SwiftData
import Testing

@testable import Habits

/// Finishing a workout: what is left, the summary, and writing plan changes to the template.
@MainActor
struct FinishWorkoutTests {
    let context: ModelContext
    let store: GymStore
    let template: WorkoutTemplate
    let session: Session
    let squat = ExerciseDef(movement: "Squat")
    private let start = Date(timeIntervalSince1970: 1_000_000)

    /// PUSH. CHEST (note "Slow"): Bench Press 4 × 8 @ 185, Cable Fly 3 × 12 @ 30. TRI: Dips 3 × 10 @ BW.
    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
        template = WorkoutTemplate(title: "PUSH")
        context.insert(template)
        context.insert(squat)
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

    private func templateNames() -> [[String]] {
        template.orderedGroups.map { $0.orderedExercises.compactMap { $0.exerciseDef?.movement } }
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

    @Test func updatingTheTemplateWritesThePlanAndKeepsItsNotes() throws {
        let bench = try exercise("Bench Press")
        try store.logNextSet(on: bench, reps: 8, weight: 185)
        try store.setNote("Felt heavy", on: try #require(bench.group))
        try store.addExercise(
            squat, goal: TemplateDraft.Goal(sets: 5, reps: 5, weight: 225), toNewGroup: "LEGS", in: session)
        var draft = TemplateDraft(session)
        draft.removeExercise(draft.groups[0].exercises[1].id)
        draft.setGoal(TemplateDraft.Goal(sets: 5, reps: 8, weight: 185), for: draft.groups[0].exercises[0].id)
        try store.updatePlan(of: session, to: draft)
        try store.finish(session)
        let logged = SessionDetail(session)
        #expect(!session.planChanges.isEmpty)

        try store.updateTemplate(from: session)

        #expect(templateNames() == [["Bench Press"], ["Dips"], ["Squat"]])
        #expect(template.orderedGroups.map(\.note) == ["Slow", "", ""])
        #expect(template.orderedGroups.first?.orderedExercises.first?.goalSets == 5)
        #expect(session.planChanges.isEmpty)
        #expect(SessionDetail(session) == logged)
        #expect(!context.hasChanges)
        // The template still makes workouts the same way.
        #expect(try store.startSession(from: template).groups.count == 3)
    }

    @Test func keepingTheTemplateLeavesItAsItWas() throws {
        try store.addExercise(
            squat, goal: TemplateDraft.Goal(weight: 225), to: try #require(try exercise("Dips").group))
        try store.finish(session)
        #expect(session.planChanges.map(\.text) == ["Added Squat to TRI"])
        #expect(templateNames() == [["Bench Press", "Cable Fly"], ["Dips"]])
    }
}
