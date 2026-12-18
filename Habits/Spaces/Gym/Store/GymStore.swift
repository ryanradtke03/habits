import Foundation
import Observation
import SwiftData

/// Why a Gym write was refused.
enum GymStoreError: Error, Equatable {
    /// A workout is already in progress. Resume or finish it before starting another.
    case workoutInProgress
}

/// The one place Gym screens read and write data, so views stay thin.
///
/// Every write saves right away: a workout logged at the gym must survive the app being killed.
/// Every save also refreshes the views that called a query, so lists never go stale.
@Observable
final class GymStore {
    @ObservationIgnored let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Goes up on every save. Queries read it, so a view that runs one updates after a write.
    private var revision = 0

    /// Saves and refreshes every view that ran a query. Use this instead of `context.save()`.
    func save() throws {
        try context.save()
        revision += 1
    }

    /// Runs a fetch that the calling view tracks.
    private func fetch<Model: PersistentModel>(_ descriptor: FetchDescriptor<Model>) throws -> [Model] {
        _ = revision
        return try context.fetch(descriptor)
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
        return try fetch(descriptor).first
    }

    /// The session with this stable ID, or nil if there is none.
    func session(id: UUID) throws -> Session? {
        var descriptor = FetchDescriptor<Session>(predicate: #Predicate { $0.uuid == id })
        descriptor.fetchLimit = 1
        return try fetch(descriptor).first
    }

    /// Finished workouts, newest first.
    func finishedSessions() throws -> [Session] {
        let finished = SessionStatus.finished.rawValue
        return try fetch(
            FetchDescriptor<Session>(
                predicate: #Predicate { $0.statusRaw == finished },
                sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
            )
        )
    }

    /// How many workouts exist, finished or not.
    func sessionCount() throws -> Int {
        _ = revision
        return try context.fetchCount(FetchDescriptor<Session>())
    }

    /// Templates, most recently used first; never-used templates last, by title.
    func templates() throws -> [WorkoutTemplate] {
        let all = try fetch(FetchDescriptor<WorkoutTemplate>(sortBy: [SortDescriptor(\.title)]))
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
    ///
    /// Only one workout can be in progress, so this throws `GymStoreError.workoutInProgress` if
    /// there already is one.
    @discardableResult
    func startSession(from template: WorkoutTemplate, at date: Date = .now) throws -> Session {
        guard try inProgressSession() == nil else { throw GymStoreError.workoutInProgress }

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
        try save()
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
        try save()
        return entry
    }

    /// Marks a session finished. Finishing an already-finished session keeps its original time.
    func finish(_ session: Session, at date: Date = .now) throws {
        guard session.status == .inProgress else { return }
        session.status = .finished
        session.finishedAt = date
        try save()
    }
}
