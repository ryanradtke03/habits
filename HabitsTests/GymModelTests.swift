import Foundation
import SwiftData
import Testing

@testable import Habits

/// Checks the delete rules on the Gym models. Broader data-layer tests come in I3e.
struct GymModelTests {
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        container = try ModelContainer(
            for: Schema(versionedSchema: GymSchemaV1.self),
            migrationPlan: GymMigrationPlan.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        context = ModelContext(container)
    }

    @Test func deletingTemplateCascadesToChildrenButKeepsSessions() throws {
        let bench = ExerciseDef(movement: "Bench Press")
        let template = WorkoutTemplate(title: "CHEST and TRI")
        let group = TemplateGroup(title: "Main", order: 0)
        group.exercises.append(TemplateExercise(exerciseDef: bench, goalSets: 3, goalReps: 8, order: 0))
        template.groups.append(group)

        let session = Session(title: "CHEST and TRI", template: template)
        let sessionGroup = SessionGroup(title: "Main", order: 0)
        let sessionExercise = SessionExercise(exerciseDef: bench, goalSets: 3, goalReps: 8, order: 0)
        sessionExercise.sets.append(SetEntry(reps: 8, weight: 135))
        sessionGroup.exercises.append(sessionExercise)
        session.groups.append(sessionGroup)

        context.insert(template)
        context.insert(session)
        try context.save()

        context.delete(template)
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<WorkoutTemplate>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<TemplateGroup>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<TemplateExercise>()) == 0)

        let sessions = try context.fetch(FetchDescriptor<Session>())
        #expect(sessions.count == 1)
        #expect(sessions.first?.template == nil)
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<ExerciseDef>()) == 1)
    }

    @Test func deletingSessionCascadesToGroupsExercisesAndSets() throws {
        let session = Session(title: "LEGS")
        let group = SessionGroup(title: "Main", order: 0)
        let exercise = SessionExercise(exerciseDef: nil, goalSets: 3, goalReps: 5, order: 0)
        exercise.sets.append(SetEntry(reps: 5, weight: 225))
        group.exercises.append(exercise)
        session.groups.append(group)
        context.insert(session)
        try context.save()

        context.delete(session)
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<SessionGroup>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<SessionExercise>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 0)
    }
}
