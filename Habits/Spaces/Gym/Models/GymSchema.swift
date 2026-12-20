import Foundation
import SwiftData

/// Version 2 of the Gym data model: every record has a `uuid`, so a backup can tell which records
/// it already holds (8.2). The `@Model` classes live in extensions of this enum.
///
/// To change a model later: freeze this enum as it is (as `GymSchemaV1` is), copy it to
/// `GymSchemaV3`, edit the copy, repoint the typealiases below, and add a stage to
/// `GymMigrationPlan`.
enum GymSchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            ExerciseDef.self,
            WorkoutTemplate.self,
            TemplateGroup.self,
            TemplateExercise.self,
            Session.self,
            SessionGroup.self,
            SessionExercise.self,
            SetEntry.self,
        ]
    }
}

/// Migrations between schema versions.
enum GymMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [GymSchemaV1.self, GymSchemaV2.self]
    }

    static var stages: [MigrationStage] {
        [v1ToV2]
    }

    /// Adds `uuid` to every record that had none. The new column starts with one shared default
    /// value, so each record then gets its own.
    static let v1ToV2 = MigrationStage.custom(
        fromVersion: GymSchemaV1.self,
        toVersion: GymSchemaV2.self,
        willMigrate: nil,
        didMigrate: { context in
            try giveEachOwnUUID(GymSchemaV2.ExerciseDef.self, in: context)
            try giveEachOwnUUID(GymSchemaV2.WorkoutTemplate.self, in: context)
            try giveEachOwnUUID(GymSchemaV2.TemplateGroup.self, in: context)
            try giveEachOwnUUID(GymSchemaV2.TemplateExercise.self, in: context)
            try giveEachOwnUUID(GymSchemaV2.SessionGroup.self, in: context)
            try giveEachOwnUUID(GymSchemaV2.SessionExercise.self, in: context)
            try giveEachOwnUUID(GymSchemaV2.SetEntry.self, in: context)
            try context.save()
        }
    )

    private static func giveEachOwnUUID<Model: PersistentModel & HasUUID>(
        _: Model.Type, in context: ModelContext
    ) throws {
        for model in try context.fetch(FetchDescriptor<Model>()) {
            model.uuid = UUID()
        }
    }
}

/// A record with a stable ID that backups use.
protocol HasUUID: AnyObject {
    var uuid: UUID { get set }
}

extension ExerciseDef: HasUUID {}
extension WorkoutTemplate: HasUUID {}
extension TemplateGroup: HasUUID {}
extension TemplateExercise: HasUUID {}
extension Session: HasUUID {}
extension SessionGroup: HasUUID {}
extension SessionExercise: HasUUID {}
extension SetEntry: HasUUID {}

// The rest of the app always uses these names, so a schema bump only changes this block.
typealias ExerciseDef = GymSchemaV2.ExerciseDef
typealias WorkoutTemplate = GymSchemaV2.WorkoutTemplate
typealias TemplateGroup = GymSchemaV2.TemplateGroup
typealias TemplateExercise = GymSchemaV2.TemplateExercise
typealias Session = GymSchemaV2.Session
typealias SessionGroup = GymSchemaV2.SessionGroup
typealias SessionExercise = GymSchemaV2.SessionExercise
typealias SetEntry = GymSchemaV2.SetEntry
