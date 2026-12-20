import Foundation
import SwiftData
import Testing

@testable import Habits

/// How a workout's changes to its plan are found, for the "Update template?" prompt.
@MainActor
struct PlanChangesTests {
    let context: ModelContext
    let bench = ExerciseDef(movement: "Bench Press")
    let fly = ExerciseDef(movement: "Cable Fly")
    let dips = ExerciseDef(movement: "Dips")
    let pushdown = ExerciseDef(movement: "Pushdown", variant: "Rope")

    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        [bench, fly, dips, pushdown].forEach(context.insert)
        try context.save()
    }

    private func exercise(_ definition: ExerciseDef, _ sets: Int = 3, weight: Double? = 100) -> WorkoutPlan.Exercise {
        WorkoutPlan.Exercise(
            definition: definition.persistentModelID, name: definition.displayName,
            goal: TemplateDraft.Goal(sets: sets, reps: 10, weight: weight))
    }

    /// CHEST: Bench Press, Cable Fly. TRI: Dips.
    private var push: WorkoutPlan {
        WorkoutPlan(groups: [
            .init(title: "CHEST", exercises: [exercise(bench), exercise(fly)]),
            .init(title: "TRI", exercises: [exercise(dips)]),
        ])
    }

    private func texts(_ plan: WorkoutPlan) -> [String] {
        push.changes(to: plan).map(\.text)
    }

    @Test func theSamePlanHasNoChanges() {
        #expect(push.changes(to: push).isEmpty)
    }

    @Test func addingAndRemovingExercisesIsNamed() {
        let plan = WorkoutPlan(groups: [
            .init(title: "CHEST", exercises: [exercise(bench)]),
            .init(title: "TRI", exercises: [exercise(dips), exercise(pushdown)]),
        ])
        #expect(texts(plan) == ["Added Pushdown (Rope) to TRI", "Removed Cable Fly from CHEST"])
    }

    @Test func addingAndRemovingGroupsIsNamed() {
        let plan = WorkoutPlan(groups: [
            .init(title: "CHEST", exercises: [exercise(bench), exercise(fly)]),
            .init(title: "ARMS", exercises: [exercise(pushdown)]),
        ])
        #expect(texts(plan) == ["Added group ARMS with Pushdown (Rope)", "Removed group TRI"])
    }

    @Test func anExerciseMovedToAnotherGroupIsAMoveNotARemoval() {
        let plan = WorkoutPlan(groups: [
            .init(title: "CHEST", exercises: [exercise(bench), exercise(fly), exercise(dips)]),
            .init(title: "TRI", exercises: []),
        ])
        #expect(texts(plan) == ["Moved Dips from TRI to CHEST"])
    }

    @Test func anExerciseMovedIntoANewGroupIsAMove() {
        let plan = WorkoutPlan(groups: [
            .init(title: "CHEST", exercises: [exercise(bench), exercise(fly)]),
            .init(title: "FINISHER", exercises: [exercise(dips), exercise(pushdown)]),
        ])
        #expect(
            texts(plan) == [
                "Added group FINISHER with Pushdown (Rope)", "Moved Dips from TRI to FINISHER", "Removed group TRI",
            ])
    }

    @Test func reorderingIsFoundForExercisesAndGroups() {
        let plan = WorkoutPlan(groups: [
            .init(title: "TRI", exercises: [exercise(dips)]),
            .init(title: "CHEST", exercises: [exercise(fly), exercise(bench)]),
        ])
        #expect(texts(plan) == ["Reordered exercises in CHEST", "Reordered groups"])
    }

    @Test func removingAnExerciseIsNotAReorder() {
        let plan = WorkoutPlan(groups: [
            .init(title: "CHEST", exercises: [exercise(fly)]),
            .init(title: "TRI", exercises: [exercise(dips)]),
        ])
        #expect(texts(plan) == ["Removed Bench Press from CHEST"])
    }

    @Test func goalChangesAreNamedWithTheNewGoal() {
        let plan = WorkoutPlan(groups: [
            .init(title: "CHEST", exercises: [exercise(bench, 4, weight: 185), exercise(fly)]),
            .init(title: "TRI", exercises: [exercise(dips)]),
        ])
        #expect(texts(plan) == ["Changed Bench Press goal to 4 × 10 @ 185 lb"])
    }

    @Test func groupTitlesMatchIgnoringCase() {
        let plan = WorkoutPlan(groups: [
            .init(title: "Chest", exercises: [exercise(bench), exercise(fly)]),
            .init(title: "TRI", exercises: [exercise(dips)]),
        ])
        #expect(push.changes(to: plan).isEmpty)
    }

    @Test func theSameExerciseTwiceIsMatchedInOrder() {
        let twice = WorkoutPlan(groups: [.init(title: "CHEST", exercises: [exercise(bench), exercise(bench, 2)])])
        let changed = WorkoutPlan(groups: [.init(title: "CHEST", exercises: [exercise(bench), exercise(bench, 5)])])
        #expect(twice.changes(to: changed).map(\.text) == ["Changed Bench Press goal to 5 × 10 @ 100 lb"])
    }

    @Test func aWorkoutComparesWithItsTemplate() throws {
        let store = GymStore(context: context)
        let template = WorkoutTemplate(title: "PUSH")
        context.insert(template)
        let chest = TemplateGroup(title: "CHEST", order: 0)
        template.groups = [chest]
        chest.exercises = [
            TemplateExercise(exerciseDef: bench, goalSets: 4, goalReps: 8, goalWeight: 185, order: 0),
            TemplateExercise(
                exerciseDef: dips, goalSets: 3, goalReps: 10, goalWeight: 20, isBodyweight: true, order: 1),
        ]
        try store.save()
        let session = try store.startSession(from: template)
        #expect(session.planChanges.isEmpty)

        let group = try #require(session.groups.first)
        let bench = try #require(group.exercises.first { $0.exerciseDef == self.bench })
        bench.goalSets = 5
        group.exercises.removeAll { $0.exerciseDef == dips }
        #expect(
            session.planChanges.map(\.text) == [
                "Changed Bench Press goal to 5 × 8 @ 185 lb", "Removed Dips from CHEST",
            ])

        context.delete(template)
        try context.save()
        #expect(session.planChanges.isEmpty)
    }
}
