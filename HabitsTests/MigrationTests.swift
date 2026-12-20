import Foundation
import SwiftData
import Testing

@testable import Habits

/// Opening a store made by schema V1 with the app's V2 schema (8.2a adds a UUID to every record).
@MainActor
struct MigrationTests {
    @Test func aVersion1StoreMigratesAndEveryRecordGetsItsOwnUUID() throws {
        let url = URL.temporaryDirectory.appending(path: "migration-\(UUID().uuidString).store")
        defer {
            for suffix in ["", "-wal", "-shm"] {
                try? FileManager.default.removeItem(at: URL(filePath: url.path() + suffix))
            }
        }
        let sessionID = try makeVersion1Store(at: url)

        let context = ModelContext(try AppModelContainer.onDisk(at: url))
        let exercises = try context.fetch(FetchDescriptor<ExerciseDef>())
        let templateExercises = try context.fetch(FetchDescriptor<TemplateExercise>())
        let sets = try context.fetch(FetchDescriptor<SetEntry>())
        let sessions = try context.fetch(FetchDescriptor<Session>())

        #expect(exercises.map(\.displayName).sorted() == ["Bench Press", "Squat (Front)"])
        #expect(sessions.map(\.uuid) == [sessionID])
        #expect(sessions.first?.template?.title == "PUSH")
        #expect(sets.map(\.reps).sorted() == [7, 8])
        var ids: [UUID] = exercises.map(\.uuid) + templateExercises.map(\.uuid) + sets.map(\.uuid)
        ids += try context.fetch(FetchDescriptor<WorkoutTemplate>()).map(\.uuid)
        ids += try context.fetch(FetchDescriptor<TemplateGroup>()).map(\.uuid)
        ids += try context.fetch(FetchDescriptor<SessionGroup>()).map(\.uuid)
        ids += try context.fetch(FetchDescriptor<SessionExercise>()).map(\.uuid)
        #expect(ids.count == 10)
        #expect(Set(ids).count == ids.count)
    }

    /// A store as schema V1 wrote it: two exercises, a template, and a finished workout with two sets.
    private func makeVersion1Store(at url: URL) throws -> UUID {
        let schema = Schema(versionedSchema: GymSchemaV1.self)
        let container = try ModelContainer(
            for: schema, configurations: ModelConfiguration(schema: schema, url: url))
        let context = ModelContext(container)
        let bench = GymSchemaV1.ExerciseDef(movement: "Bench Press")
        let squat = GymSchemaV1.ExerciseDef(movement: "Squat", variant: "Front")
        let template = GymSchemaV1.WorkoutTemplate(title: "PUSH")
        let group = GymSchemaV1.TemplateGroup(title: "CHEST", order: 0)
        [bench, squat].forEach(context.insert)
        context.insert(template)
        template.groups = [group]
        group.exercises = [
            GymSchemaV1.TemplateExercise(exerciseDef: bench, goalSets: 4, goalReps: 8, order: 0),
            GymSchemaV1.TemplateExercise(exerciseDef: squat, goalSets: 3, goalReps: 5, order: 1),
        ]
        let session = GymSchemaV1.Session(title: "PUSH", statusRaw: "finished")
        context.insert(session)
        session.template = template
        let sessionGroup = GymSchemaV1.SessionGroup(title: "CHEST", order: 0)
        session.groups = [sessionGroup]
        let exercise = GymSchemaV1.SessionExercise(exerciseDef: bench, goalSets: 4, goalReps: 8, order: 0)
        sessionGroup.exercises = [exercise]
        exercise.sets = [
            GymSchemaV1.SetEntry(reps: 8, weight: 185, loggedAt: .now),
            GymSchemaV1.SetEntry(reps: 7, weight: 185, loggedAt: .now.addingTimeInterval(90)),
        ]
        try context.save()
        return session.uuid
    }
}
