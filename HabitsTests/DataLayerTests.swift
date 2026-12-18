import Foundation
import SwiftData
import Testing

@testable import Habits

/// Proves the data-layer rules from I3e: order survives a save, cascades behave,
/// and starting a session copies the template exactly. Delete rules are also in `GymModelTests`.
struct DataLayerTests {
    let container: ModelContainer
    let context: ModelContext
    let store: GymStore

    init() throws {
        container = try AppModelContainer.inMemory()
        context = ModelContext(container)
        store = GymStore(context: context)
    }

    /// Two groups with two exercises each, inserted out of order on purpose.
    private func makeChestTemplate() -> (WorkoutTemplate, bench: ExerciseDef, dips: ExerciseDef) {
        let bench = ExerciseDef(movement: "Bench Press")
        let incline = ExerciseDef(movement: "Bench Press", variant: "Incline")
        let dips = ExerciseDef(movement: "Dips")
        let pushdown = ExerciseDef(movement: "Tricep Pushdown")

        let template = WorkoutTemplate(title: "CHEST and TRI")

        let triceps = TemplateGroup(title: "Triceps", note: "Superset", order: 1)
        triceps.exercises.append(TemplateExercise(exerciseDef: pushdown, goalSets: 3, goalReps: 12, goalWeight: 50, order: 1))
        triceps.exercises.append(TemplateExercise(exerciseDef: dips, goalSets: 3, goalReps: 10, isBodyweight: true, order: 0))

        let chest = TemplateGroup(title: "Chest", order: 0)
        chest.exercises.append(TemplateExercise(exerciseDef: incline, goalSets: 3, goalReps: 10, goalWeight: 155, order: 1))
        chest.exercises.append(TemplateExercise(exerciseDef: bench, goalSets: 4, goalReps: 8, goalWeight: 185, order: 0))

        template.groups.append(triceps)
        template.groups.append(chest)
        context.insert(template)
        return (template, bench, dips)
    }

    // MARK: - Order

    @Test func orderIsPreservedAfterSave() throws {
        _ = makeChestTemplate()
        try context.save()

        // Read back through a separate context so nothing comes from in-memory object state.
        let fresh = ModelContext(container)
        let template = try #require(try fresh.fetch(FetchDescriptor<WorkoutTemplate>()).first)

        #expect(template.orderedGroups.map(\.title) == ["Chest", "Triceps"])
        #expect(template.orderedGroups[0].orderedExercises.map { $0.exerciseDef?.displayName } == [
            "Bench Press", "Bench Press (Incline)",
        ])
        #expect(template.orderedGroups[1].orderedExercises.map { $0.exerciseDef?.displayName } == [
            "Dips", "Tricep Pushdown",
        ])
    }

    @Test func sessionOrderIsPreservedAfterSave() throws {
        let (template, _, _) = makeChestTemplate()
        try store.startSession(from: template)

        let fresh = ModelContext(container)
        let session = try #require(try fresh.fetch(FetchDescriptor<Session>()).first)

        #expect(session.orderedGroups.map(\.title) == ["Chest", "Triceps"])
        #expect(session.orderedGroups.map { $0.orderedExercises.map(\.order) } == [[0, 1], [0, 1]])
    }

    // MARK: - Cascades

    @Test func deletingTemplateGroupCascadesToItsExercisesOnly() throws {
        let (template, _, _) = makeChestTemplate()
        try context.save()

        let triceps = try #require(template.orderedGroups.last)
        context.delete(triceps)
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<TemplateGroup>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<TemplateExercise>()) == 2)
        #expect(try context.fetchCount(FetchDescriptor<ExerciseDef>()) == 4)
    }

    @Test func deletingTemplateLeavesStartedSessionsIntact() throws {
        let (template, _, _) = makeChestTemplate()
        let session = try store.startSession(from: template)
        let exercise = try #require(session.orderedGroups.first?.orderedExercises.first)
        try store.logSet(on: exercise, reps: 8, weight: 185)
        try store.finish(session)

        context.delete(template)
        try context.save()

        let sessions = try store.finishedSessions()
        #expect(sessions.count == 1)
        #expect(sessions.first?.template == nil)
        #expect(sessions.first?.orderedGroups.count == 2)
        #expect(sessions.first?.orderedGroups.flatMap(\.exercises).count == 4)
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 1)
    }

    // MARK: - Starting a session

    @Test func startingSessionCopiesEveryGroupExerciseAndGoal() throws {
        let (template, bench, dips) = makeChestTemplate()

        let session = try store.startSession(from: template)

        let templateGroups = template.orderedGroups
        let sessionGroups = session.orderedGroups
        #expect(sessionGroups.count == templateGroups.count)

        for (templateGroup, sessionGroup) in zip(templateGroups, sessionGroups) {
            #expect(sessionGroup.title == templateGroup.title)
            #expect(sessionGroup.note == templateGroup.note)
            #expect(sessionGroup.order == templateGroup.order)

            let templateExercises = templateGroup.orderedExercises
            let sessionExercises = sessionGroup.orderedExercises
            #expect(sessionExercises.count == templateExercises.count)

            for (goal, copy) in zip(templateExercises, sessionExercises) {
                #expect(copy.exerciseDef === goal.exerciseDef)
                #expect(copy.goalSets == goal.goalSets)
                #expect(copy.goalReps == goal.goalReps)
                #expect(copy.goalWeight == goal.goalWeight)
                #expect(copy.isBodyweight == goal.isBodyweight)
                #expect(copy.order == goal.order)
                #expect(copy.sets.isEmpty)
            }
        }

        // Spot-check concrete values so the test can't pass by comparing two empty lists.
        let firstChest = try #require(sessionGroups.first?.orderedExercises.first)
        #expect(firstChest.exerciseDef === bench)
        #expect(firstChest.goalSets == 4 && firstChest.goalReps == 8 && firstChest.goalWeight == 185)
        let firstTriceps = try #require(sessionGroups.last?.orderedExercises.first)
        #expect(firstTriceps.exerciseDef === dips)
        #expect(firstTriceps.isBodyweight && firstTriceps.goalWeight == nil)
    }

    @Test func sessionCopyIsIndependentOfLaterTemplateEdits() throws {
        let (template, _, _) = makeChestTemplate()
        let session = try store.startSession(from: template)

        let templateBench = try #require(template.orderedGroups.first?.orderedExercises.first)
        templateBench.goalWeight = 225
        template.orderedGroups.first?.title = "Renamed"
        try context.save()

        #expect(session.orderedGroups.first?.title == "Chest")
        #expect(session.orderedGroups.first?.orderedExercises.first?.goalWeight == 185)
    }
}
