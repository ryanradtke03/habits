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
        on exercise: SessionExercise, reps: Int, weight: Double?, note: String = "", at date: Date = .now
    ) throws -> SetEntry {
        try logSet(
            on: exercise, reps: reps, weight: exercise.isBodyweight ? nil : Self.storedWeight(weight),
            isBodyweight: exercise.isBodyweight, note: note.trimmed, at: date)
    }

    /// Changes a logged set's reps and weight. A bodyweight set keeps no weight, and 0 pounds means
    /// none.
    func update(_ set: SetEntry, reps: Int, weight: Double?) throws {
        set.reps = reps
        set.weight = set.isBodyweight ? nil : Self.storedWeight(weight)
        try saveOrRollBack()
    }

    /// Deletes a logged set. The sets after it move up a number.
    func delete(_ set: SetEntry) throws {
        context.delete(set)
        try saveOrRollBack()
    }

    /// Saves a note on a workout, group, exercise or set, without the spaces around it.
    ///
    /// Called as the note is typed. No list shows notes, so only views that read `noteRevision` update.
    func setNote(_ note: String, on item: some HasNote) throws {
        let trimmed = note.trimmed
        guard item.note != trimmed else { return }
        item.note = trimmed
        do {
            try context.save()
            noteRevision += 1
        } catch {
            context.rollback()
            throw error
        }
    }

    /// The workout, group, exercise or set with this ID, or nil if it was deleted.
    ///
    /// Not `registeredModel(for:)`: screens keep copies of the values, so nothing may hold the model
    /// itself, and a saved model that nothing holds can leave the context.
    func model<Model: PersistentModel>(_ id: PersistentIdentifier) -> Model? {
        // `model(for:)` also returns an object for a deleted ID.
        var descriptor = FetchDescriptor<Model>(predicate: #Predicate { $0.persistentModelID == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private static func storedWeight(_ weight: Double?) -> Double? {
        weight.flatMap { $0 > 0 ? $0 : nil }
    }
}

/// Something in a workout that can have a note.
protocol HasNote: AnyObject {
    var note: String { get set }
}

extension Session: HasNote {}
extension SessionGroup: HasNote {}
extension SessionExercise: HasNote {}
extension SetEntry: HasNote {}
