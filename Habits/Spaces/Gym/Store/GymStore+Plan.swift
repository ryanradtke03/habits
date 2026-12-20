import Foundation
import SwiftData

/// Changes to a workout's plan while it is being logged: exercises and groups added, moved or
/// removed, and goals changed. The template it came from never changes here.
extension GymStore {
    /// The goal a newly added exercise starts with: the one it had the last time it was in a
    /// workout, else in a template, else the default with no weight yet.
    func suggestedGoal(for definition: ExerciseDef) -> TemplateDraft.Goal {
        let lastWorkout = definition.sessionExercises
            .filter { $0.group?.session != nil }
            .max { ($0.group?.session?.createdAt ?? .distantPast) < ($1.group?.session?.createdAt ?? .distantPast) }
        if let lastWorkout {
            return TemplateDraft.Goal(
                sets: lastWorkout.goalSets, reps: lastWorkout.goalReps, weight: lastWorkout.goalWeight,
                isBodyweight: lastWorkout.isBodyweight)
        }
        if let template = definition.templateExercises.first {
            return TemplateDraft.Goal(
                sets: template.goalSets, reps: template.goalReps, weight: template.goalWeight,
                isBodyweight: template.isBodyweight)
        }
        return TemplateDraft.Goal()
    }

    /// Adds an exercise at the end of a group of the workout.
    ///
    /// If saving fails, nothing is added and the error is thrown.
    @discardableResult
    func addExercise(
        _ definition: ExerciseDef, goal: TemplateDraft.Goal, to group: SessionGroup
    ) throws -> SessionExercise {
        let exercise = SessionExercise(
            exerciseDef: definition, goalSets: goal.sets, goalReps: goal.reps,
            goalWeight: goal.isBodyweight ? nil : goal.weight, isBodyweight: goal.isBodyweight,
            order: (group.exercises.map(\.order).max() ?? -1) + 1)
        group.exercises.append(exercise)
        try saveOrRollBack()
        return exercise
    }

    /// Adds a group at the end of the workout with one exercise in it. A group is never empty, so
    /// it is only made with its first exercise.
    ///
    /// If saving fails, nothing is added and the error is thrown.
    @discardableResult
    func addExercise(
        _ definition: ExerciseDef, goal: TemplateDraft.Goal, toNewGroup title: String, in session: Session
    ) throws -> SessionExercise {
        let group = SessionGroup(title: title.trimmed, order: (session.groups.map(\.order).max() ?? -1) + 1)
        session.groups.append(group)
        return try addExercise(definition, goal: goal, to: group)
    }
}
