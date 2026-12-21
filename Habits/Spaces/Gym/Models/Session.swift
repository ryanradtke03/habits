import Foundation
import SwiftData

/// Whether a workout is still being logged.
enum SessionStatus: String, Codable, CaseIterable {
    case inProgress
    case finished
}

extension GymSchemaV3 {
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
        /// Exercises in the same group that share this ID form one "Pick N" slot, e.g. pick 1 of
        /// Shoulder Pulls, Rear Delt Flys and Face Pulls. Nil for an ordinary exercise.
        var choiceID: UUID?
        /// How many of the slot's exercises to do. The same on every one in the slot; 0 outside one.
        var choicePick: Int = 0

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
