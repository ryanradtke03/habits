import Foundation
import SwiftData

/// Version 1 of the Gym data model, frozen as it shipped so stores made by it can migrate.
///
/// Never edit these classes. The app uses `GymSchemaV2`; `GymMigrationPlan` moves a V1 store to it.
enum GymSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            ExerciseDef.self, WorkoutTemplate.self, TemplateGroup.self, TemplateExercise.self,
            Session.self, SessionGroup.self, SessionExercise.self, SetEntry.self,
        ]
    }

    @Model
    final class ExerciseDef {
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
    }

    @Model
    final class WorkoutTemplate {
        var title: String
        var createdAt: Date
        var lastUsedAt: Date?
        @Relationship(deleteRule: .cascade, inverse: \TemplateGroup.template)
        var groups: [TemplateGroup] = []
        @Relationship(deleteRule: .nullify, inverse: \Session.template)
        var sessions: [Session] = []

        init(title: String, createdAt: Date = .now) {
            self.title = title
            self.createdAt = createdAt
        }
    }

    @Model
    final class TemplateGroup {
        var title: String
        var note: String
        var order: Int
        var template: WorkoutTemplate?
        @Relationship(deleteRule: .cascade, inverse: \TemplateExercise.group)
        var exercises: [TemplateExercise] = []

        init(title: String, order: Int) {
            self.title = title
            self.note = ""
            self.order = order
        }
    }

    @Model
    final class TemplateExercise {
        var goalSets: Int
        var goalReps: Int
        var goalWeight: Double?
        var isBodyweight: Bool
        var order: Int
        var group: TemplateGroup?
        var exerciseDef: ExerciseDef?

        init(exerciseDef: ExerciseDef?, goalSets: Int, goalReps: Int, order: Int) {
            self.exerciseDef = exerciseDef
            self.goalSets = goalSets
            self.goalReps = goalReps
            self.isBodyweight = false
            self.order = order
        }
    }

    @Model
    final class Session {
        var uuid: UUID
        var title: String
        var createdAt: Date
        var finishedAt: Date?
        var statusRaw: String
        var note: String
        var template: WorkoutTemplate?
        @Relationship(deleteRule: .cascade, inverse: \SessionGroup.session)
        var groups: [SessionGroup] = []

        init(title: String, createdAt: Date = .now, statusRaw: String) {
            self.uuid = UUID()
            self.title = title
            self.createdAt = createdAt
            self.statusRaw = statusRaw
            self.note = ""
        }
    }

    @Model
    final class SessionGroup {
        var title: String
        var note: String
        var order: Int
        var session: Session?
        @Relationship(deleteRule: .cascade, inverse: \SessionExercise.group)
        var exercises: [SessionExercise] = []

        init(title: String, order: Int) {
            self.title = title
            self.note = ""
            self.order = order
        }
    }

    @Model
    final class SessionExercise {
        var goalSets: Int
        var goalReps: Int
        var goalWeight: Double?
        var isBodyweight: Bool
        var note: String
        var order: Int
        var group: SessionGroup?
        var exerciseDef: ExerciseDef?
        @Relationship(deleteRule: .cascade, inverse: \SetEntry.exercise)
        var sets: [SetEntry] = []

        init(exerciseDef: ExerciseDef?, goalSets: Int, goalReps: Int, order: Int) {
            self.exerciseDef = exerciseDef
            self.goalSets = goalSets
            self.goalReps = goalReps
            self.isBodyweight = false
            self.note = ""
            self.order = order
        }
    }

    @Model
    final class SetEntry {
        var reps: Int
        var weight: Double?
        var isBodyweight: Bool
        var loggedAt: Date
        var note: String
        var exercise: SessionExercise?

        init(reps: Int, weight: Double?, loggedAt: Date) {
            self.reps = reps
            self.weight = weight
            self.isBodyweight = false
            self.loggedAt = loggedAt
            self.note = ""
        }
    }
}
