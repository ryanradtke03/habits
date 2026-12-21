import Foundation
import SwiftData

// MARK: - Export (8.2)

extension GymStore {
    /// Everything in the store as a backup, in a fixed order so the same data gives the same file.
    func backup(settings: GymBackup.Settings = .current, at date: Date = .now) throws -> GymBackup {
        let exercises = Self.inFileOrder(try context.fetch(FetchDescriptor<ExerciseDef>()), by: \.createdAt)
        let templates = Self.inFileOrder(try context.fetch(FetchDescriptor<WorkoutTemplate>()), by: \.createdAt)
        let sessions = Self.inFileOrder(try context.fetch(FetchDescriptor<Session>()), by: \.createdAt)

        return GymBackup(
            exportedAt: date,
            settings: settings,
            exercises: exercises.map {
                GymBackup.Exercise(id: $0.uuid, movement: $0.movement, variant: $0.variant, createdAt: $0.createdAt)
            },
            templates: templates.map(Self.backup),
            sessions: sessions.map(Self.backup)
        )
    }

    /// Oldest first, by the date as the file writes it (to the millisecond), then by UUID. Sorting by
    /// the exact date would put two records in the same millisecond in a different order once they
    /// are imported.
    private static func inFileOrder<Model: HasUUID>(_ models: [Model], by date: KeyPath<Model, Date>) -> [Model] {
        models
            .map { (key: GymBackup.dateText($0[keyPath: date]) + $0.uuid.uuidString, model: $0) }
            .sorted { $0.key < $1.key }
            .map(\.model)
    }

    private static func backup(_ template: WorkoutTemplate) -> GymBackup.Template {
        GymBackup.Template(
            id: template.uuid, title: template.title, createdAt: template.createdAt,
            lastUsedAt: template.lastUsedAt,
            groups: template.orderedGroups.map { group in
                GymBackup.TemplateGroup(
                    id: group.uuid, title: group.title, note: group.note, order: group.order,
                    exercises: group.orderedExercises.map { exercise in
                        GymBackup.TemplateExercise(
                            id: exercise.uuid, exerciseID: exercise.exerciseDef?.uuid, goalSets: exercise.goalSets,
                            goalReps: exercise.goalReps, goalWeight: exercise.goalWeight,
                            isBodyweight: exercise.isBodyweight, order: exercise.order,
                            choiceID: exercise.choiceID, choicePick: exercise.choiceID.map { _ in exercise.choicePick })
                    })
            })
    }

    private static func backup(_ session: Session) -> GymBackup.Session {
        GymBackup.Session(
            id: session.uuid, title: session.title, createdAt: session.createdAt, finishedAt: session.finishedAt,
            status: session.status, note: session.note, templateID: session.template?.uuid,
            groups: session.orderedGroups.map { group in
                GymBackup.SessionGroup(
                    id: group.uuid, title: group.title, note: group.note, order: group.order,
                    exercises: group.orderedExercises.map { exercise in
                        GymBackup.SessionExercise(
                            id: exercise.uuid, exerciseID: exercise.exerciseDef?.uuid, goalSets: exercise.goalSets,
                            goalReps: exercise.goalReps, goalWeight: exercise.goalWeight,
                            isBodyweight: exercise.isBodyweight, note: exercise.note, order: exercise.order,
                            sets: inFileOrder(exercise.sets, by: \.loggedAt).map { set in
                                GymBackup.SetEntry(
                                    id: set.uuid, reps: set.reps, weight: set.weight, isBodyweight: set.isBodyweight,
                                    loggedAt: set.loggedAt, note: set.note)
                            },
                            choiceID: exercise.choiceID, choicePick: exercise.choiceID.map { _ in exercise.choicePick })
                    })
            })
    }
}
