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

    /// Saves a workout's rearranged plan: groups and exercises in their new order and groups,
    /// new ones added, goals changed, and the ones left out deleted with their logged sets. Notes
    /// and the sets of the exercises kept stay as they are.
    ///
    /// Throws `GymStoreError.incompleteTemplate` if something in it still needs fixing. If saving
    /// fails, the workout goes back to how it was and the error is thrown.
    func updatePlan(of session: Session, to draft: TemplateDraft) throws {
        guard draft.firstPartToFix(existingTitles: []) == nil else { throw GymStoreError.incompleteTemplate }

        let oldGroups = session.groups
        let oldExercises = oldGroups.flatMap(\.exercises)
        var keptGroups: Set<PersistentIdentifier> = []
        var keptExercises: Set<PersistentIdentifier> = []

        for (groupOrder, draftGroup) in draft.groups.enumerated() {
            let group: SessionGroup
            if let existing = oldGroups.first(where: { $0.persistentModelID == draftGroup.source }) {
                group = existing
                keptGroups.insert(existing.persistentModelID)
            } else {
                group = SessionGroup(title: "", order: groupOrder)
                session.groups.append(group)
            }
            group.title = draftGroup.trimmedTitle
            group.note = draftGroup.trimmedNote
            group.order = groupOrder

            for (order, draftExercise) in draftGroup.exercises.enumerated() {
                let goal = draftExercise.goal
                let exercise: SessionExercise
                if let existing = oldExercises.first(where: { $0.persistentModelID == draftExercise.source }) {
                    exercise = existing
                    keptExercises.insert(existing.persistentModelID)
                    if exercise.group != group { exercise.group = group }
                } else {
                    exercise = SessionExercise(
                        exerciseDef: draftExercise.definition, goalSets: 0, goalReps: 0, order: 0)
                    group.exercises.append(exercise)
                }
                exercise.goalSets = goal.sets
                exercise.goalReps = goal.reps
                exercise.goalWeight = goal.isBodyweight ? nil : goal.weight
                exercise.isBodyweight = goal.isBodyweight
                exercise.order = order
            }
        }

        oldExercises.filter { !keptExercises.contains($0.persistentModelID) }.forEach(context.delete)
        oldGroups.filter { !keptGroups.contains($0.persistentModelID) }.forEach(context.delete)
        try saveOrRollBack()
    }
}
