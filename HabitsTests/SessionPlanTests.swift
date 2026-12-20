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

    // MARK: - Rearranging

    @Test func aRearrangedPlanKeepsSetsAndNotes() throws {
        let bench = try #require(try group("CHEST").exercises.first { $0.exerciseDef?.movement == "Bench Press" })
        try store.logNextSet(on: bench, reps: 8, weight: 185)
        try store.setNote("Belt on", on: bench)

        var draft = TemplateDraft(session)
        // TRI first, Bench Press moved into it, and Dips' goal changed.
        draft.moveGroup(draft.groups[1].id, to: 0)
        let benchID = try #require(draft.groups[1].exercises.first?.id)
        draft.moveExercise(benchID, to: TemplateDraft.ExerciseGap(group: draft.groups[0].id, index: 1))
        let dips = try #require(draft.groups[0].exercises.first)
        draft.setGoal(TemplateDraft.Goal(sets: 4, reps: 12, isBodyweight: true), for: dips.id)
        try store.updatePlan(of: session, to: draft)

        #expect(names == [["Dips", "Bench Press"], ["Cable Fly"]])
        #expect(session.orderedGroups.map(\.note) == ["", "Slow"])
        let moved = try #require(try group("TRI").orderedExercises.last)
        #expect(moved.persistentModelID == bench.persistentModelID)
        #expect(moved.sets.count == 1)
        #expect(moved.note == "Belt on")
        #expect(try group("TRI").orderedExercises.first?.goalSets == 4)
        #expect(
            session.planChanges.map(\.text) == [
                "Changed Dips goal to 4 × 12 @ BW", "Moved Bench Press from CHEST to TRI", "Reordered groups",
            ])
    }

    @Test func removingExercisesAndGroupsDeletesThemWithTheirSets() throws {
        let fly = try #require(try group("CHEST").exercises.first { $0.exerciseDef?.movement == "Cable Fly" })
        try store.logNextSet(on: fly, reps: 12, weight: 30)

        var draft = TemplateDraft(session)
        let original = draft
        draft.removeGroup(draft.groups[1].id)
        let flyID = try #require(draft.groups[0].exercises.last?.id)
        draft.removeExercise(flyID)
        #expect(draft.removedExercisesWithSets(since: original).map(\.definition.movement) == ["Cable Fly"])
        try store.updatePlan(of: session, to: draft)

        #expect(names == [["Bench Press"]])
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<SessionGroup>()) == 1)
        #expect(session.planChanges.map(\.text) == ["Removed Cable Fly from CHEST", "Removed group TRI"])
    }

    @Test func groupsAndExercisesAddedInTheEditorAreSaved() throws {
        var draft = TemplateDraft(session)
        let legs = draft.addGroup()
        draft.groups[2].title = "LEGS"
        draft.addExercise(squat, to: legs)
        draft.addExercise(squat, to: draft.groups[0].id)
        draft.setGoal(TemplateDraft.Goal(weight: 225), for: draft.groups[2].exercises[0].id)
        draft.setGoal(TemplateDraft.Goal(weight: 135), for: draft.groups[0].exercises[2].id)
        #expect(draft.removedExercisesWithSets(since: TemplateDraft(session)).isEmpty)
        try store.updatePlan(of: session, to: draft)

        #expect(names == [["Bench Press", "Cable Fly", "Squat"], ["Dips"], ["Squat"]])
        #expect(session.planChanges.map(\.text) == ["Added Squat to CHEST", "Added group LEGS with Squat"])
    }

    @Test func aPlanWithSomethingToFixIsNotSaved() throws {
        var draft = TemplateDraft(session)
        draft.addExercise(squat, to: draft.groups[0].id)
        #expect(throws: GymStoreError.incompleteTemplate) { try store.updatePlan(of: session, to: draft) }
        #expect(names == [["Bench Press", "Cable Fly"], ["Dips"]])
    }
}
