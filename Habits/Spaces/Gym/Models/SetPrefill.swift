import Foundation

/// The most likely values for the next set, ready to confirm with one tap.
struct SetPrefill: Equatable {
    /// Where the values came from.
    enum Source: Equatable {
        /// The set before it, by number.
        case previousSet(Int)
        /// The last time this exercise was done in another workout.
        case lastTime
        case goal

        /// "From set 2", "From last time" or "From your goal".
        var text: String {
            switch self {
            case .previousSet(let number): "From set \(number)"
            case .lastTime: "From last time"
            case .goal: "From your goal"
            }
        }
    }

    let reps: Int
    /// In pounds. Nil for bodyweight exercises, and when no weight is known.
    let weight: Double?
    let source: Source

    /// The previous set of this exercise in this workout if there is one, else the last one logged
    /// in any other workout, else the goal.
    init(for exercise: SessionExercise) {
        let done = exercise.orderedSets
        if let previous = done.last {
            self.init(previous, for: exercise, source: .previousSet(done.count))
        } else if let last = exercise.lastSetInOtherSessions {
            self.init(last, for: exercise, source: .lastTime)
        } else {
            self.init(
                reps: exercise.goalReps, weight: exercise.isBodyweight ? nil : exercise.goalWeight, source: .goal)
        }
    }

    /// Whether this is a bodyweight exercise is up to the exercise, not the earlier set. If that
    /// one was bodyweight and this isn't, only the goal knows a weight.
    private init(_ set: SetEntry, for exercise: SessionExercise, source: Source) {
        let weight = set.isBodyweight ? exercise.goalWeight : set.weight
        self.init(reps: set.reps, weight: exercise.isBodyweight ? nil : weight, source: source)
    }

    private init(reps: Int, weight: Double?, source: Source) {
        self.reps = reps
        self.weight = weight
        self.source = source
    }
}

extension SessionExercise {
    /// The last set logged for the same library exercise in any other workout.
    fileprivate var lastSetInOtherSessions: SetEntry? {
        let session = group?.session
        return (exerciseDef?.sessionExercises ?? [])
            .filter { $0.group?.session != session }
            .flatMap(\.sets)
            .max { $0.loggedAt < $1.loggedAt }
    }
}
