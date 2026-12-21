import Foundation

extension Session {
    /// The first exercise that counts, in plan order, with fewer sets logged than its goal. Nil when
    /// every planned set is done.
    var nextPlannedExercise: SessionExercise? {
        orderedGroups.lazy.flatMap { ChoicePlan.counted($0.orderedExercises) }.first { $0.sets.count < $0.goalSets }
    }

    /// Goal sets across the exercises that count: in a "Pick N" slot only N options do.
    var setsPlanned: Int {
        groups.reduce(0) { $0 + ChoicePlan.setsPlanned($1.orderedExercises) }
    }
}

extension WorkoutActivityAttributes.NextSet {
    /// The next set of an exercise, with the values the log screen would prefill.
    init(exercise: SessionExercise) {
        let prefill = SetPrefill(for: exercise)
        let reps = prefill.reps == 1 ? "1 rep" : "\(prefill.reps) reps"
        let load = exercise.isBodyweight ? WeightText.bodyweight : prefill.weight.map(WeightText.pounds)
        let amount = load.map { "\(reps) × \($0)" } ?? reps
        self.init(
            exerciseID: exercise.uuid,
            exerciseName: exercise.exerciseDef?.displayName ?? "Exercise",
            detail: "Set \(exercise.sets.count + 1) of \(exercise.goalSets) · \(amount)",
            reps: prefill.reps,
            weight: prefill.weight
        )
    }
}

extension GymStore {
    /// The store Live Activity buttons write through. Set when the app opens.
    static weak var forIntents: GymStore?

    /// Logs a set from the Live Activity's Log Set button. Does nothing if the workout is no longer
    /// in progress or the exercise is gone.
    func logPlannedSet(session id: UUID, exercise exerciseID: UUID, reps: Int, weight: Double?) throws {
        guard let session = try session(id: id), session.status == .inProgress,
            let exercise = session.groups.flatMap(\.exercises).first(where: { $0.uuid == exerciseID })
        else { return }
        try logNextSet(on: exercise, reps: reps, weight: weight)
    }
}
