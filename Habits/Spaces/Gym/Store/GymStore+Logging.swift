import Foundation
import SwiftData

/// What changes while working out. Every change saves at once; if that fails, the workout goes back
/// to how it was and the error is thrown.
extension GymStore {
    /// Records one set on an exercise in an in-progress session.
    @discardableResult
    func logSet(
        on exercise: SessionExercise,
        reps: Int,
        weight: Double?,
        isBodyweight: Bool = false,
        note: String = "",
        at date: Date = .now
    ) throws -> SetEntry {
        let entry = SetEntry(reps: reps, weight: weight, isBodyweight: isBodyweight, loggedAt: date, note: note)
        exercise.sets.append(entry)
        try saveOrRollBack()
        return entry
    }

    /// Records the next set as entered on screen: a bodyweight exercise has no weight, and 0 pounds
    /// means none.
    @discardableResult
    func logNextSet(
        on exercise: SessionExercise, reps: Int, weight: Double?, at date: Date = .now
    ) throws -> SetEntry {
        try logSet(
            on: exercise, reps: reps, weight: exercise.isBodyweight ? nil : Self.storedWeight(weight),
            isBodyweight: exercise.isBodyweight, at: date)
    }

    private static func storedWeight(_ weight: Double?) -> Double? {
        weight.flatMap { $0 > 0 ? $0 : nil }
    }
}
