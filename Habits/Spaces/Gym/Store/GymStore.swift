import Foundation
import Observation
import SwiftData

/// Why a Gym write was refused.
enum GymStoreError: Error, Equatable {
    /// A workout is already in progress. Resume or finish it before starting another.
    case workoutInProgress
    /// The template is missing something, or its name is taken.
    case incompleteTemplate
    /// Another exercise already has this name, or the name is empty. Merge them instead.
    case nameTaken
    /// The exercise is in a template or workout, so it can't be deleted. Merge it instead.
    case exerciseInUse
    /// The workout has logged sets, so it can only be finished, not discarded.
    case workoutHasSets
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

    /// Goes up when a note is saved. Only the workout screen shows notes as they are typed, so it
    /// alone reads this, and lists don't refresh on every key.
    var noteRevision = 0

    /// Abandoned workouts the user chose to keep going with since the app opened (10.1).
    @ObservationIgnored var keptGoing: Set<UUID> = []

    /// Keeps the Live Activity in step with the workout in progress. Nil in tests and previews.
    @ObservationIgnored var liveActivity: WorkoutActivityController?

    /// Saves and refreshes every view that ran a query. Use this instead of `context.save()`.
    func save() throws {
        try context.save()
        revision += 1
        syncLiveActivity()
    }

    /// Shows, updates or ends the Live Activity to match the workout in progress.
    func syncLiveActivity() {
        guard let liveActivity else { return }
        liveActivity.sync(to: (try? inProgressSession()).map(WorkoutActivitySnapshot.init))
    }

    /// Runs a fetch that the calling view tracks.
    func fetch<Model: PersistentModel>(_ descriptor: FetchDescriptor<Model>) throws -> [Model] {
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

    /// Templates, most recently used first. One never used counts from when it was made, so a new
    /// one is at the top. Ties are in title order.
    func templates() throws -> [WorkoutTemplate] {
        let all = try fetch(FetchDescriptor<WorkoutTemplate>(sortBy: [SortDescriptor(\.title)]))
        return all.sorted { ($0.lastUsedAt ?? $0.createdAt) > ($1.lastUsedAt ?? $1.createdAt) }
    }

    /// The names already taken, for a new template or for changes to `template`.
    func templateTitles(except template: WorkoutTemplate? = nil) throws -> [String] {
        try templates().filter { $0 != template }.map(\.title)
    }

    /// Every exercise in the library, most recently used in a workout first; never-used ones last.
    /// Ties are in name order.
    func exercises() throws -> [ExerciseDef] {
        try fetch(FetchDescriptor<ExerciseDef>())
            .map { (exercise: $0, lastUsedAt: $0.lastUsedAt ?? .distantPast) }
            .sorted { lhs, rhs in
                if lhs.lastUsedAt != rhs.lastUsedAt { return lhs.lastUsedAt > rhs.lastUsedAt }
                return lhs.exercise.listName.localizedStandardCompare(rhs.exercise.listName) == .orderedAscending
            }
            .map(\.exercise)
    }

    /// The exercise with this movement and variant, or nil if there is none. Upper and lower case
    /// and spaces around them don't matter, and a blank variant is the same as none.
    func exercise(movement: String, variant: String?) throws -> ExerciseDef? {
        try exercises(movement: movement, variant: variant).first
    }

    /// Every exercise with this movement and variant, by the same rule as `exercise(movement:variant:)`.
    func exercises(movement: String, variant: String?) throws -> [ExerciseDef] {
        func isSame(_ lhs: String?, _ rhs: String?) -> Bool {
            (lhs ?? "").trimmed.localizedCaseInsensitiveCompare((rhs ?? "").trimmed) == .orderedSame
        }
        return try fetch(FetchDescriptor<ExerciseDef>())
            .filter { isSame($0.movement, movement) && isSame($0.variant, variant) }
    }

    // MARK: - Writes

    /// Adds an exercise to the library, or returns the one that already has this movement and
    /// variant, unchanged.
    ///
    /// If saving fails, nothing is added and the error is thrown.
    func findOrCreateExercise(movement: String, variant: String?) throws -> ExerciseDef {
        if let existing = try exercise(movement: movement, variant: variant) { return existing }
        let variant = (variant ?? "").trimmed
        let exercise = ExerciseDef(movement: movement.trimmed, variant: variant.isEmpty ? nil : variant)
        context.insert(exercise)
        try saveOrRollBack()
        return exercise
    }

    /// Saves a finished draft as a new template, with its groups and exercises in order.
    ///
    /// Throws `GymStoreError.incompleteTemplate` if something in it still needs fixing. If saving
    /// fails, nothing is added and the error is thrown.
    @discardableResult
    func createTemplate(from draft: TemplateDraft, at date: Date = .now) throws -> WorkoutTemplate {
        guard draft.firstPartToFix(existingTitles: try templateTitles()) == nil else {
            throw GymStoreError.incompleteTemplate
        }

        let template = WorkoutTemplate(title: draft.trimmedTitle, createdAt: date)
        context.insert(template)
        addGroups(of: draft, to: template)
        try saveOrRollBack()
        return template
    }

    /// Saves an edited draft over its template. Workouts already started from it keep their own
    /// copies, so only future ones change.
    ///
    /// Throws `GymStoreError.incompleteTemplate` if something in it still needs fixing. If saving
    /// fails, the template goes back to how it was and the error is thrown.
    func update(_ template: WorkoutTemplate, to draft: TemplateDraft) throws {
        guard draft.firstPartToFix(existingTitles: try templateTitles(except: template)) == nil else {
            throw GymStoreError.incompleteTemplate
        }

        template.title = draft.trimmedTitle
        // Nothing else points at a template's groups, so new ones can take their place.
        let oldGroups = template.groups
        template.groups = []
        oldGroups.forEach(context.delete)
        addGroups(of: draft, to: template)
        try saveOrRollBack()
    }

    /// Deletes a template with its groups and goals. Workouts started from it stay, and so does the
    /// exercise library. Cannot be undone.
    ///
    /// If saving fails, the template stays and the error is thrown.
    func delete(_ template: WorkoutTemplate) throws {
        context.delete(template)
        try saveOrRollBack()
    }

    func addGroups(of draft: TemplateDraft, to template: WorkoutTemplate) {
        for (groupOrder, draftGroup) in draft.groups.enumerated() {
            let group = TemplateGroup(title: draftGroup.trimmedTitle, note: draftGroup.trimmedNote, order: groupOrder)
            template.groups.append(group)
            for (order, exercise) in draftGroup.exercises.enumerated() {
                let goal = exercise.goal
                group.exercises.append(
                    TemplateExercise(
                        exerciseDef: exercise.definition,
                        goalSets: goal.sets,
                        goalReps: goal.reps,
                        goalWeight: goal.isBodyweight ? nil : goal.weight,
                        isBodyweight: goal.isBodyweight,
                        order: order,
                        choice: exercise.choice
                    )
                )
            }
        }
    }

    /// Starts a session that copies every group, exercise and goal from the template, in order.
    ///
    /// Only one workout can be in progress, so this throws `GymStoreError.workoutInProgress` if
    /// there already is one. If saving fails, nothing is started and the error is thrown.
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
                        order: templateExercise.order,
                        choiceID: templateExercise.choiceID,
                        choicePick: templateExercise.choicePick
                    )
                )
            }
        }

        template.lastUsedAt = date
        try saveOrRollBack()
        return session
    }

    /// Marks a session finished. Finishing an already-finished session keeps its original time.
    func finish(_ session: Session, at date: Date = .now) throws {
        guard session.status == .inProgress else { return }
        session.status = .finished
        session.finishedAt = date
        try save()
    }

    /// Saves an edited copy of a session: its notes, its sets' reps, weights and notes, and any
    /// deleted sets. Only touches the session, never the template it came from.
    ///
    /// If saving fails, the session goes back to how it was and the error is thrown.
    func update(_ session: Session, to detail: SessionDetail) throws {
        let groups = Dictionary(uniqueKeysWithValues: detail.groups.map { ($0.id, $0) })
        let exercises = Dictionary(
            uniqueKeysWithValues: detail.groups.flatMap(\.exercises).map { ($0.id, $0) })

        session.note = detail.note.trimmed
        for group in session.groups {
            guard let edited = groups[group.persistentModelID] else { continue }
            group.note = edited.note.trimmed
            for exercise in group.exercises {
                guard let edited = exercises[exercise.persistentModelID] else { continue }
                exercise.note = edited.note.trimmed
                update(exercise.sets, to: edited.sets)
            }
        }

        try saveOrRollBack()
    }

    /// Deletes a session with its groups, exercises and sets. The template and the exercise
    /// library stay. Cannot be undone.
    ///
    /// If saving fails, the session stays and the error is thrown.
    func delete(_ session: Session) throws {
        context.delete(session)
        try saveOrRollBack()
    }

    /// Saves, or puts everything back to how it was and throws the error.
    func saveOrRollBack() throws {
        do {
            try save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private func update(_ sets: [SetEntry], to edited: [SessionDetail.LoggedSet]) {
        for set in sets {
            if let edited = edited.first(where: { $0.id == set.persistentModelID }) {
                set.reps = edited.reps
                set.weight = edited.weight
                set.note = edited.note.trimmed
            } else {
                context.delete(set)
            }
        }
    }
}
