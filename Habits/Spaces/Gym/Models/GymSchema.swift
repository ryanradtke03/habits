import Foundation
import SwiftData

/// Version 1 of the Gym data model. The `@Model` classes live in extensions of this enum.
///
/// To change a model later: copy this enum to `GymSchemaV2`, edit the copy, repoint the
/// typealiases below at V2, and add a migration stage to `GymMigrationPlan`.
enum GymSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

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

/// Migrations between schema versions. Empty until there is a V2.
enum GymMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [GymSchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}

// The rest of the app always uses these names, so a schema bump only changes this block.
typealias ExerciseDef = GymSchemaV1.ExerciseDef
typealias WorkoutTemplate = GymSchemaV1.WorkoutTemplate
typealias TemplateGroup = GymSchemaV1.TemplateGroup
typealias TemplateExercise = GymSchemaV1.TemplateExercise
typealias Session = GymSchemaV1.Session
typealias SessionGroup = GymSchemaV1.SessionGroup
typealias SessionExercise = GymSchemaV1.SessionExercise
typealias SetEntry = GymSchemaV1.SetEntry
