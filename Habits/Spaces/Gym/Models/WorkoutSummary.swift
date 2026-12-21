import Foundation
import SwiftData

/// The numbers shown when a workout is finished.
struct WorkoutSummary: Equatable {
    struct Exercise: Equatable, Identifiable {
        let id: PersistentIdentifier
        let name: String
        let totals: ExerciseTotals
    }

    /// "52m", or "1h 5m".
    let duration: String
    /// In workout order.
    let exercises: [Exercise]

    /// - Parameter end: When it ended, if it isn't finished yet.
    init(_ detail: SessionDetail, end: Date = .now) {
        duration = SessionHistory.duration(from: detail.startedAt, to: detail.finishedAt ?? end)
        exercises = detail.groups.flatMap(\.exercises).map {
            Exercise(id: $0.id, name: $0.name, totals: ExerciseTotals($0))
        }
    }

    /// Exercises with every goal set logged.
    var exercisesCompleted: Int { exercises.filter(\.totals.isGoalMet).count }

    /// "4 of 6".
    var exercisesText: String { "\(exercisesCompleted) of \(exercises.count)" }

    var totalSets: Int { exercises.reduce(0) { $0 + $1.totals.setsDone } }

    var totalReps: Int { exercises.reduce(0) { $0 + $1.totals.totalReps } }
}

extension SessionDetail {
    /// Goal sets not logged yet, across every exercise that counts: in a "Pick N" slot only N
    /// options do. Extra sets on one exercise don't make up for another.
    var setsRemaining: Int {
        groups.reduce(0) { $0 + ChoicePlan.setsRemaining($1.exercises) }
    }
}
