import ActivityKit
import Foundation

/// What the workout Live Activity shows. Compiled into both the app and the widget extension
/// (the `Shared` folder belongs to both targets).
nonisolated struct WorkoutActivityAttributes: ActivityAttributes, Hashable {
    /// The parts that change while working out.
    struct ContentState: Codable, Hashable {
        /// Sets logged so far.
        var setsDone: Int
        /// Goal sets across every exercise in the workout.
        var setsPlanned: Int
        /// The next planned set, or nil when every planned set is done.
        var next: NextSet?

        /// Sets done out of sets planned, from 0 to 1. 0 when nothing is planned.
        var progress: Double {
            guard setsPlanned > 0 else { return 0 }
            return min(1, Double(setsDone) / Double(setsPlanned))
        }
    }

    /// The next set to log, with the values Log Set will record (L3).
    struct NextSet: Codable, Hashable {
        /// The `SessionExercise.uuid` it belongs to.
        var exerciseID: UUID
        /// "Bench Press (Incline)".
        var exerciseName: String
        /// "Set 3 of 4 · 8 reps × 185 lb".
        var detail: String
        var reps: Int
        /// In pounds. Nil for bodyweight or when no weight is known.
        var weight: Double?
    }

    /// The workout's `Session.uuid`.
    var sessionID: UUID
    /// The workout's title, e.g. "PUSH".
    var title: String
    /// When the workout started. The timer counts up from here.
    var startedAt: Date

    /// Opens the workout in the app. Matches `DeepLink.url(forSession:)`.
    var sessionURL: URL {
        URL(string: "habits://gym/session/\(sessionID.uuidString)") ?? URL(fileURLWithPath: "/")
    }
}
