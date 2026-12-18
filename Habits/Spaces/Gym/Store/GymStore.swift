import Foundation
import Observation
import SwiftData

/// The one place Gym screens read and write data, so views stay thin.
///
/// Every write saves right away: a workout logged at the gym must survive the app being killed.
@Observable
final class GymStore {
    @ObservationIgnored let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Queries

    /// The workout currently being logged, if any.
    func inProgressSession() throws -> Session? {
        let inProgress = SessionStatus.inProgress.rawValue
        var descriptor = FetchDescriptor<Session>(
            predicate: #Predicate { $0.statusRaw == inProgress },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    /// The session with this stable ID, or nil if there is none.
    func session(id: UUID) throws -> Session? {
        var descriptor = FetchDescriptor<Session>(predicate: #Predicate { $0.uuid == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    /// Finished workouts, newest first.
    func finishedSessions() throws -> [Session] {
        let finished = SessionStatus.finished.rawValue
        return try context.fetch(
            FetchDescriptor<Session>(
                predicate: #Predicate { $0.statusRaw == finished },
                sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
            )
        )
    }

    /// Templates, most recently used first; never-used templates last, by title.
    func templates() throws -> [WorkoutTemplate] {
        let all = try context.fetch(FetchDescriptor<WorkoutTemplate>(sortBy: [SortDescriptor(\.title)]))
        return all.sorted { lhs, rhs in
            switch (lhs.lastUsedAt, rhs.lastUsedAt) {
            case (let left?, let right?): return left > right
            case (.some, .none): return true
            case (.none, .some): return false
            case (.none, .none): return false  // keep title order from the fetch
            }
        }
    }

    // MARK: - Writes

    /// Starts a session that copies every group, exercise and goal from the template, in order.
    @discardableResult
    func startSession(from template: WorkoutTemplate, at date: Date = .now) throws -> Session {
        let session = Session(title: template.title, createdAt: date, template: template)
        context.insert(session)

        for templateGroup in template.orderedGroups {
            let group = SessionGroup(title: templateGroup.title, note: templateGroup.note, order: templateGroup.order)
            session.groups.append(group)
            for templateExercise in templateGroup.orderedExercises {
                group.exercises.append(
                    SessionExercise(
                        exerciseDef: templateExercise.exerciseDef,
                        goalSets: templateExercise.goalSets,
                        goalReps: templateExercise.goalReps,
                        goalWeight: templateExercise.goalWeight,
                        isBodyweight: templateExercise.isBodyweight,
                        order: templateExercise.order
                    )
                )
            }
        }

        template.lastUsedAt = date
        try context.save()
        return session
    }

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
        try context.save()
        return entry
    }

    /// Marks a session finished. Finishing an already-finished session keeps its original time.
    func finish(_ session: Session, at date: Date = .now) throws {
        guard session.status == .inProgress else { return }
        session.status = .finished
        session.finishedAt = date
        try context.save()
    }
}
