import Foundation
import SwiftData

/// Managing the exercise library: rename, merge and delete (M9). Templates and workouts point at
/// the library's exercises, so every change shows everywhere at once.
extension GymStore {
    /// Every exercise in the library, unsorted. The Exercises list orders them itself.
    func allExercises() throws -> [ExerciseDef] {
        try fetch(FetchDescriptor<ExerciseDef>())
    }

    /// The other exercise already called this, ignoring case and spaces around it, if any.
    func exercise(movement: String, variant: String?, other exercise: ExerciseDef) throws -> ExerciseDef? {
        try exercises(movement: movement, variant: variant).first { $0 != exercise }
    }

    /// Changes an exercise's movement and variant. Every template and past workout shows the new
    /// name, because they all point at this exercise.
    ///
    /// Throws `GymStoreError.nameTaken` if another exercise has this name: merge them instead. If
    /// saving fails, the name goes back and the error is thrown.
    func rename(_ exercise: ExerciseDef, movement: String, variant: String?) throws {
        guard !movement.trimmed.isEmpty else { throw GymStoreError.nameTaken }
        guard try self.exercise(movement: movement, variant: variant, other: exercise) == nil else {
            throw GymStoreError.nameTaken
        }
        let variant = (variant ?? "").trimmed
        exercise.movement = movement.trimmed
        exercise.variant = variant.isEmpty ? nil : variant
        try saveOrRollBack()
    }

    /// Moves every template and workout reference from `merged` to `keep`, then deletes the
    /// merged-away exercises. Logged sets don't change.
    ///
    /// If saving fails, nothing changes and the error is thrown.
    func merge(_ merged: [ExerciseDef], into keep: ExerciseDef) throws {
        for exercise in merged where exercise != keep {
            for item in Array(exercise.templateExercises) { item.exerciseDef = keep }
            for item in Array(exercise.sessionExercises) { item.exerciseDef = keep }
            context.delete(exercise)
        }
        try saveOrRollBack()
    }

    /// Deletes an exercise no template or workout uses.
    ///
    /// Throws `GymStoreError.exerciseInUse` if one does: merge it instead. If saving fails, it
    /// stays and the error is thrown.
    func delete(_ exercise: ExerciseDef) throws {
        guard !ExerciseUsage(exercise).isUsed else { throw GymStoreError.exerciseInUse }
        context.delete(exercise)
        try saveOrRollBack()
    }
}
