import Foundation
import SwiftData

/// What an import added and skipped, for the summary at the end.
struct ImportSummary: Equatable {
    var mode: ImportMode
    var exercises = 0
    var templates = 0
    var sessions = 0
    /// Records already on the phone, by UUID. Only a merge skips any.
    var skipped = 0

    /// "Added 12 workouts, 2 templates and 5 exercises. Skipped 30 duplicates."
    var message: String {
        let parts = [
            GymBackup.count(sessions, "workout"), GymBackup.count(templates, "template"),
            GymBackup.count(exercises, "exercise"),
        ]
        let list = parts.dropLast().joined(separator: ", ") + " and " + (parts.last ?? "")
        switch mode {
        case .replace:
            return "Restored \(list)."
        case .merge:
            let added = sessions + templates + exercises == 0 ? "Nothing new to add." : "Added \(list)."
            return skipped == 0 ? added : "\(added) Skipped \(GymBackup.count(skipped, "duplicate"))."
        }
    }
}

// MARK: - Import (8.3)

extension GymStore {
    /// Writes a backup into the store in one transaction: if anything fails, the store is left as it
    /// was and the error is thrown.
    ///
    /// Merge adds the records whose UUID is new and skips the rest; a template whose title is taken
    /// gets a number after it. Replace deletes everything first. Either way only one workout stays
    /// in progress: any other is finished at its last set.
    @discardableResult
    func importBackup(_ backup: GymBackup, mode: ImportMode, now: Date = .now) throws -> ImportSummary {
        do {
            let summary = try write(backup, mode: mode, now: now)
            try save()
            return summary
        } catch {
            context.rollback()
            throw error
        }
    }

    /// Deletes every Gym record without saving. Cannot be undone once saved.
    ///
    /// Deletes object by object: SwiftData's batch `delete(model:)` refuses rows whose inverse
    /// relationships need nullifying (Core Data error 134050).
    func deleteEverything() throws {
        try deleteAll(SetEntry.self)
        try deleteAll(SessionExercise.self)
        try deleteAll(SessionGroup.self)
        try deleteAll(Session.self)
        try deleteAll(TemplateExercise.self)
        try deleteAll(TemplateGroup.self)
        try deleteAll(WorkoutTemplate.self)
        try deleteAll(ExerciseDef.self)
    }

    private func deleteAll<Model: PersistentModel>(_: Model.Type) throws {
        for model in try context.fetch(FetchDescriptor<Model>()) {
            context.delete(model)
        }
    }

    private func write(_ backup: GymBackup, mode: ImportMode, now: Date) throws -> ImportSummary {
        var summary = ImportSummary(mode: mode)
        var exercises: [UUID: ExerciseDef] = [:]
        var templates: [UUID: WorkoutTemplate] = [:]
        var sessionIDs: Set<UUID> = []
        var localInProgress: Session?

        if mode == .replace {
            try deleteEverything()
        } else {
            for exercise in try context.fetch(FetchDescriptor<ExerciseDef>()) { exercises[exercise.uuid] = exercise }
            for template in try context.fetch(FetchDescriptor<WorkoutTemplate>()) {
                templates[template.uuid] = template
            }
            sessionIDs = Set(try context.fetch(FetchDescriptor<Session>()).map(\.uuid))
            localInProgress = try inProgressSession()
        }

        for record in backup.exercises {
            guard exercises[record.id] == nil else {
                summary.skipped += 1
                continue
            }
            let exercise = ExerciseDef(movement: record.movement, variant: record.variant, createdAt: record.createdAt)
            exercise.uuid = record.id
            context.insert(exercise)
            exercises[record.id] = exercise
            summary.exercises += 1
        }

        var titles = Set(templates.values.map { $0.title.lowercased() })
        for record in backup.templates {
            guard templates[record.id] == nil else {
                summary.skipped += 1
                continue
            }
            let template = try insert(record, title: Self.unique(record.title, in: &titles), exercises: exercises)
            templates[record.id] = template
            summary.templates += 1
        }

        var imported: [Session] = []
        for record in backup.sessions {
            guard !sessionIDs.contains(record.id) else {
                summary.skipped += 1
                continue
            }
            let template = record.templateID.flatMap { templates[$0] }
            imported.append(try insert(record, template: template, exercises: exercises))
            sessionIDs.insert(record.id)
            summary.sessions += 1
        }

        finishExtraWorkouts(keeping: localInProgress, imported: imported)
        return summary
    }

    /// "PUSH", or "PUSH 2" when that title is taken. Adds the result to `titles`.
    private static func unique(_ title: String, in titles: inout Set<String>) -> String {
        var candidate = title
        var number = 2
        while titles.contains(candidate.lowercased()) {
            candidate = "\(title) \(number)"
            number += 1
        }
        titles.insert(candidate.lowercased())
        return candidate
    }

    /// The exercise a record points at. A missing ID means the exercise was deleted; an ID that
    /// isn't in the backup or on the phone means the file is damaged.
    private static func exercise(_ id: UUID?, in exercises: [UUID: ExerciseDef]) throws -> ExerciseDef? {
        guard let id else { return nil }
        guard let exercise = exercises[id] else { throw BackupError.damaged }
        return exercise
    }

    private func insert(
        _ record: GymBackup.Template, title: String, exercises: [UUID: ExerciseDef]
    ) throws -> WorkoutTemplate {
        let template = WorkoutTemplate(title: title, createdAt: record.createdAt, lastUsedAt: record.lastUsedAt)
        template.uuid = record.id
        context.insert(template)
        for groupRecord in record.groups {
            let group = TemplateGroup(title: groupRecord.title, note: groupRecord.note, order: groupRecord.order)
            group.uuid = groupRecord.id
            template.groups.append(group)
            for item in groupRecord.exercises {
                let exercise = TemplateExercise(
                    exerciseDef: try Self.exercise(item.exerciseID, in: exercises), goalSets: item.goalSets,
                    goalReps: item.goalReps, goalWeight: item.goalWeight, isBodyweight: item.isBodyweight,
                    order: item.order, choiceID: item.choiceID, choicePick: item.choicePick ?? 0)
                exercise.uuid = item.id
                group.exercises.append(exercise)
            }
        }
        return template
    }

    private func insert(
        _ record: GymBackup.Session, template: WorkoutTemplate?, exercises: [UUID: ExerciseDef]
    ) throws -> Session {
        let session = Session(
            uuid: record.id, title: record.title, createdAt: record.createdAt, finishedAt: record.finishedAt,
            status: record.status, note: record.note, template: template)
        context.insert(session)
        for groupRecord in record.groups {
            let group = SessionGroup(title: groupRecord.title, note: groupRecord.note, order: groupRecord.order)
            group.uuid = groupRecord.id
            session.groups.append(group)
            for item in groupRecord.exercises {
                let exercise = SessionExercise(
                    exerciseDef: try Self.exercise(item.exerciseID, in: exercises), goalSets: item.goalSets,
                    goalReps: item.goalReps, goalWeight: item.goalWeight, isBodyweight: item.isBodyweight,
                    note: item.note, order: item.order, choiceID: item.choiceID, choicePick: item.choicePick ?? 0)
                exercise.uuid = item.id
                group.exercises.append(exercise)
                for setRecord in item.sets {
                    let set = SetEntry(
                        reps: setRecord.reps, weight: setRecord.weight, isBodyweight: setRecord.isBodyweight,
                        loggedAt: setRecord.loggedAt, note: setRecord.note)
                    set.uuid = setRecord.id
                    exercise.sets.append(set)
                }
            }
        }
        return session
    }

    /// Only one workout can be in progress. The phone's own one wins, else the newest imported one;
    /// every other is finished at its last set, or at its start if it has none.
    private func finishExtraWorkouts(keeping local: Session?, imported: [Session]) {
        let unfinished = imported.filter { $0.status == .inProgress }.sorted { $0.createdAt > $1.createdAt }
        let keep = local ?? unfinished.first
        for session in unfinished where session !== keep {
            session.status = .finished
            session.finishedAt = session.lastActivityAt
        }
    }
}

extension Session {
    /// When the last set was logged, or when the workout started if no set was.
    var lastActivityAt: Date {
        groups.flatMap(\.exercises).flatMap(\.sets).map(\.loggedAt).max() ?? createdAt
    }
}
