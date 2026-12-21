import Foundation
import SwiftData

/// Version 3 of the Gym data model: exercises can share a "Pick N" choice slot (`choiceID`,
/// `choicePick`). The `@Model` classes live in extensions of this enum.
///
/// To change a model later: freeze this enum as it is (as `GymSchemaV2` is), copy it to
/// `GymSchemaV4`, edit the copy, repoint the typealiases below, and add a stage to
/// `GymMigrationPlan`.
enum GymSchemaV3: VersionedSchema {
    static let versionIdentifier = Schema.Version(3, 0, 0)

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
        [GymSchemaV1.self, GymSchemaV2.self, GymSchemaV3.self]
    }

    static var stages: [MigrationStage] {
        [v1ToV2, v2ToV3]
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

    /// Adds the choice slot fields. Every existing exercise starts outside any slot.
    static let v2ToV3 = MigrationStage.lightweight(fromVersion: GymSchemaV2.self, toVersion: GymSchemaV3.self)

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
typealias ExerciseDef = GymSchemaV3.ExerciseDef
typealias WorkoutTemplate = GymSchemaV3.WorkoutTemplate
typealias TemplateGroup = GymSchemaV3.TemplateGroup
typealias TemplateExercise = GymSchemaV3.TemplateExercise
typealias Session = GymSchemaV3.Session
typealias SessionGroup = GymSchemaV3.SessionGroup
typealias SessionExercise = GymSchemaV3.SessionExercise
typealias SetEntry = GymSchemaV3.SetEntry
