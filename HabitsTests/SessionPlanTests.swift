import Foundation
import SwiftData
import Testing

@testable import Habits

/// Changes to a workout's plan while it is being logged.
@MainActor
struct SessionPlanTests {
    let context: ModelContext
    let store: GymStore
    let template: WorkoutTemplate
    let session: Session
    let squat = ExerciseDef(movement: "Squat")

    /// PUSH. CHEST: Bench Press 4 × 8 @ 185, Cable Fly 3 × 12 @ 30. TRI: Dips 3 × 10 @ BW.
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
        session = try store.startSession(from: template)
    }

    private func group(_ title: String) throws -> SessionGroup {
        try #require(session.groups.first { $0.title == title })
    }

    private var names: [[String]] {
        session.orderedGroups.map { $0.orderedExercises.compactMap { $0.exerciseDef?.movement } }
    }

    // MARK: - Adding

    @Test func anExerciseIsAddedAtTheEndOfItsGroup() throws {
        let goal = TemplateDraft.Goal(sets: 5, reps: 5, weight: 225)
        let added = try store.addExercise(squat, goal: goal, to: try group("TRI"))

        #expect(names == [["Bench Press", "Cable Fly"], ["Dips", "Squat"]])
        #expect(added.goalSets == 5 && added.goalReps == 5)
        #expect(added.goalWeight == 225)
        #expect(!context.hasChanges)
        #expect(session.planChanges.map(\.text) == ["Added Squat to TRI"])
    }

    @Test func aNewGroupIsAddedAtTheEndWithItsFirstExercise() throws {
        try store.addExercise(squat, goal: TemplateDraft.Goal(weight: 135), toNewGroup: "  LEGS ", in: session)

        #expect(session.orderedGroups.map(\.title) == ["CHEST", "TRI", "LEGS"])
        #expect(names.last == ["Squat"])
        #expect(session.planChanges.map(\.text) == ["Added group LEGS with Squat"])
    }

    @Test func aBodyweightGoalKeepsNoWeight() throws {
        let added = try store.addExercise(
            squat, goal: TemplateDraft.Goal(weight: 135, isBodyweight: true), to: try group("TRI"))
        #expect(added.isBodyweight)
        #expect(added.goalWeight == nil)
    }

    @Test func theSuggestedGoalIsTheOneUsedLastTime() throws {
        #expect(store.suggestedGoal(for: squat) == TemplateDraft.Goal())

        let legs = WorkoutTemplate(title: "LEGS")
        let main = TemplateGroup(title: "Main", order: 0)
        legs.groups = [main]
        main.exercises = [TemplateExercise(exerciseDef: squat, goalSets: 5, goalReps: 5, goalWeight: 225, order: 0)]
        context.insert(legs)
        #expect(store.suggestedGoal(for: squat) == TemplateDraft.Goal(sets: 5, reps: 5, weight: 225))

        try store.addExercise(squat, goal: TemplateDraft.Goal(sets: 3, reps: 8, weight: 245), to: try group("TRI"))
        #expect(store.suggestedGoal(for: squat) == TemplateDraft.Goal(sets: 3, reps: 8, weight: 245))
    }
}
