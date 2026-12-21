import Foundation
import SwiftData

extension GymSchemaV2 {
    /// A movement in the exercise library, such as "Bench Press" with the variant "Incline".
    ///
    /// Templates and sessions point at an `ExerciseDef` so renaming it (9.2) updates everywhere.
    @Model
    final class ExerciseDef {
        /// Stable ID that backups use to tell records apart (8.2).
        var uuid: UUID = UUID()
        var movement: String
        var variant: String?
        var createdAt: Date

        @Relationship(deleteRule: .nullify, inverse: \TemplateExercise.exerciseDef)
        var templateExercises: [TemplateExercise] = []

        @Relationship(deleteRule: .nullify, inverse: \SessionExercise.exerciseDef)
        var sessionExercises: [SessionExercise] = []

        init(movement: String, variant: String? = nil, createdAt: Date = .now) {
            self.movement = movement
            self.variant = variant
            self.createdAt = createdAt
        }

        /// "Bench Press (Incline)", or just the movement when there is no variant.
        var displayName: String {
            guard let variant, !variant.isEmpty else { return movement }
            return "\(movement) (\(variant))"
        }

        /// "Bench Press – Incline", for lists to pick from, or just the movement.
        var listName: String {
            guard let variant, !variant.isEmpty else { return movement }
            return "\(movement) – \(variant)"
        }

        /// When the latest workout with this exercise started, or nil if there is none.
        var lastUsedAt: Date? {
            sessionExercises.compactMap { $0.group?.session?.createdAt }.max()
        }
    }
}
