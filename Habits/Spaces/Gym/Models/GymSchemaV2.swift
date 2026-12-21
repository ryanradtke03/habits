import Foundation
import SwiftData

/// Version 2 of the Gym data model, frozen as it shipped so stores made by it can migrate. Every
/// record has a `uuid`, so a backup can tell which records it already holds (8.2).
///
/// Never edit these classes. The app uses `GymSchemaV3`; `GymMigrationPlan` moves a V2 store to it.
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

        var group: TemplateGroup?
        var exerciseDef: ExerciseDef?

        init(
            exerciseDef: ExerciseDef?,
            goalSets: Int,
            goalReps: Int,
            goalWeight: Double? = nil,
            isBodyweight: Bool = false,
            order: Int
        ) {
            self.exerciseDef = exerciseDef
            self.goalSets = goalSets
            self.goalReps = goalReps
            self.goalWeight = goalWeight
            self.isBodyweight = isBodyweight
            self.order = order
        }
    }

    /// One workout, started from a template or from scratch.
    ///
    /// A session copies its groups, exercises and goals at start, so later template edits
    /// or deletions never change history.
    @Model
    final class Session {
        /// Stable ID for links from outside the app, e.g. `habits://gym/session/<uuid>`
        /// and the Live Activity. `persistentModelID` can't be put in a URL.
        var uuid: UUID
        var title: String
        var createdAt: Date
        var finishedAt: Date?
        /// Stored as a raw string so it can be used in `#Predicate` queries.
        var statusRaw: String
        var note: String

        var template: WorkoutTemplate?

        @Relationship(deleteRule: .cascade, inverse: \SessionGroup.session)
        var groups: [SessionGroup] = []

        init(
            uuid: UUID = UUID(),
            title: String,
            createdAt: Date = .now,
            finishedAt: Date? = nil,
            status: SessionStatus = .inProgress,
            note: String = "",
            template: WorkoutTemplate? = nil
        ) {
            self.uuid = uuid
            self.title = title
            self.createdAt = createdAt
            self.finishedAt = finishedAt
            self.statusRaw = status.rawValue
            self.note = note
            self.template = template
        }

        var status: SessionStatus {
            get { SessionStatus(rawValue: statusRaw) ?? .inProgress }
            set { statusRaw = newValue.rawValue }
        }

        var orderedGroups: [SessionGroup] {
            groups.sorted { $0.order < $1.order }
        }

        /// How many sets are logged across every exercise.
        var setsLogged: Int {
            groups.flatMap(\.exercises).reduce(0) { $0 + $1.sets.count }
        }
    }

    /// A block of exercises inside a session, copied from a `TemplateGroup` or added mid-session.
    @Model
    final class SessionGroup {
        /// Stable ID that backups use to tell records apart (8.2).
        var uuid: UUID = UUID()
        var title: String
        var note: String
        var order: Int

        var session: Session?

        @Relationship(deleteRule: .cascade, inverse: \SessionExercise.group)
        var exercises: [SessionExercise] = []

        init(title: String, note: String = "", order: Int) {
            self.title = title
            self.note = note
            self.order = order
        }

        var orderedExercises: [SessionExercise] {
            exercises.sorted { $0.order < $1.order }
        }
    }

    /// One exercise in a session: the goal copied from the template, plus the sets actually logged.
    @Model
    final class SessionExercise {
        /// Stable ID that backups use to tell records apart (8.2).
        var uuid: UUID = UUID()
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

        init(
            exerciseDef: ExerciseDef?,
            goalSets: Int,
            goalReps: Int,
            goalWeight: Double? = nil,
            isBodyweight: Bool = false,
            note: String = "",
            order: Int
        ) {
            self.exerciseDef = exerciseDef
            self.goalSets = goalSets
            self.goalReps = goalReps
            self.goalWeight = goalWeight
            self.isBodyweight = isBodyweight
            self.note = note
            self.order = order
        }

        /// Logged sets, oldest first.
        var orderedSets: [SetEntry] {
            sets.sorted { $0.loggedAt < $1.loggedAt }
        }
    }

    /// One logged set. Named `SetEntry` to avoid clashing with Swift's `Set`.
    @Model
    final class SetEntry {
        /// Stable ID that backups use to tell records apart (8.2).
        var uuid: UUID = UUID()
        var reps: Int
        var weight: Double?
        var isBodyweight: Bool
        var loggedAt: Date
        var note: String

        var exercise: SessionExercise?

        init(
            reps: Int,
            weight: Double? = nil,
            isBodyweight: Bool = false,
            loggedAt: Date = .now,
            note: String = ""
        ) {
            self.reps = reps
            self.weight = weight
            self.isBodyweight = isBodyweight
            self.loggedAt = loggedAt
            self.note = note
        }
    }
}

extension GymSchemaV2.ExerciseDef: HasUUID {}
extension GymSchemaV2.WorkoutTemplate: HasUUID {}
extension GymSchemaV2.TemplateGroup: HasUUID {}
extension GymSchemaV2.TemplateExercise: HasUUID {}
extension GymSchemaV2.Session: HasUUID {}
extension GymSchemaV2.SessionGroup: HasUUID {}
extension GymSchemaV2.SessionExercise: HasUUID {}
extension GymSchemaV2.SetEntry: HasUUID {}
