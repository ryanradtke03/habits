import Foundation
import SwiftData

extension GymSchemaV3.TemplateExercise {
    /// A template exercise with its place in a "Pick N" slot from the editor.
    convenience init(
        exerciseDef: ExerciseDef?, goalSets: Int, goalReps: Int, goalWeight: Double?, isBodyweight: Bool, order: Int,
        choice: TemplateDraft.Choice?
    ) {
        self.init(
            exerciseDef: exerciseDef, goalSets: goalSets, goalReps: goalReps, goalWeight: goalWeight,
            isBodyweight: isBodyweight, order: order, choiceID: choice?.id, choicePick: choice?.pick ?? 0)
    }
}

extension GymSchemaV3 {
    /// A reusable workout plan, such as "CHEST and TRI".
    ///
    /// Deleting a template deletes its groups and exercises, but sessions started from it
    /// keep their own copies and only lose the link back (`Session.template` becomes nil).
    @Model
    final class WorkoutTemplate {
        /// Stable ID that backups use to tell records apart (8.2).
        var uuid: UUID = UUID()
        var title: String
        var createdAt: Date
        var lastUsedAt: Date?

        @Relationship(deleteRule: .cascade, inverse: \TemplateGroup.template)
        var groups: [TemplateGroup] = []

        @Relationship(deleteRule: .nullify, inverse: \Session.template)
        var sessions: [Session] = []

        init(title: String, createdAt: Date = .now, lastUsedAt: Date? = nil) {
            self.title = title
            self.createdAt = createdAt
            self.lastUsedAt = lastUsedAt
        }

        /// Groups in display order. SwiftData does not keep array order, so `order` is the source of truth.
        var orderedGroups: [TemplateGroup] {
            groups.sorted { $0.order < $1.order }
        }
    }

    /// A block of exercises inside a template, such as "Warm-up" or a superset.
    @Model
    final class TemplateGroup {
        /// Stable ID that backups use to tell records apart (8.2).
        var uuid: UUID = UUID()
        var title: String
        var note: String
        var order: Int

        var template: WorkoutTemplate?

        @Relationship(deleteRule: .cascade, inverse: \TemplateExercise.group)
        var exercises: [TemplateExercise] = []

        init(title: String, note: String = "", order: Int) {
            self.title = title
            self.note = note
            self.order = order
        }

        var orderedExercises: [TemplateExercise] {
            exercises.sorted { $0.order < $1.order }
        }
    }

    /// One exercise in a template group with its goal: sets × reps @ weight.
    @Model
    final class TemplateExercise {
        /// Stable ID that backups use to tell records apart (8.2).
        var uuid: UUID = UUID()
        var goalSets: Int
        var goalReps: Int
        var goalWeight: Double?
        var isBodyweight: Bool
        var order: Int
        /// Exercises in the same group that share this ID form one "Pick N" slot, e.g. pick 1 of
        /// Shoulder Pulls, Rear Delt Flys and Face Pulls. Nil for an ordinary exercise.
        var choiceID: UUID?
        /// How many of the slot's exercises to do. The same on every one in the slot; 0 outside one.
        var choicePick: Int = 0

        var group: TemplateGroup?
        var exerciseDef: ExerciseDef?

        init(
            exerciseDef: ExerciseDef?,
            goalSets: Int,
            goalReps: Int,
            goalWeight: Double? = nil,
            isBodyweight: Bool = false,
            order: Int,
            choiceID: UUID? = nil,
            choicePick: Int = 0
        ) {
            self.choiceID = choiceID
            self.choicePick = choicePick
            self.exerciseDef = exerciseDef
            self.goalSets = goalSets
            self.goalReps = goalReps
            self.goalWeight = goalWeight
            self.isBodyweight = isBodyweight
            self.order = order
        }
    }
}
