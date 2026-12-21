import Foundation
import SwiftData

/// A template while it is being written in the editor. Nothing is stored until it is saved, so
/// cancelling leaves no trace.
struct TemplateDraft: Equatable {
    /// Exactly what was typed.
    var title = ""
    /// In the order they are shown.
    var groups: [Group] = []

    /// What is saved: the title as typed, without the spaces around it.
    var trimmedTitle: String { title.trimmed }

    /// True when there is nothing in it worth keeping. Spaces alone don't count as a title.
    var isEmpty: Bool {
        trimmedTitle.isEmpty && groups.isEmpty
    }

    /// Adds an empty group at the end and returns its ID.
    mutating func addGroup() -> Group.ID {
        let group = Group()
        groups.append(group)
        return group.id
    }

    /// Adds an exercise at the end of a group. The same one can be in a template more than once.
    mutating func addExercise(_ definition: ExerciseDef, to groupID: Group.ID) {
        guard let index = groups.firstIndex(where: { $0.id == groupID }) else { return }
        groups[index].exercises.append(Exercise(definition: definition))
    }

    /// Takes an exercise out of the template. It stays in the exercise library.
    mutating func removeExercise(_ id: Exercise.ID) {
        for group in groups.indices { groups[group].exercises.removeAll { $0.id == id } }
        normalizeChoices()
    }

    mutating func removeGroup(_ id: Group.ID) {
        groups.removeAll { $0.id == id }
    }

    mutating func setGoal(_ goal: Goal, for exerciseID: Exercise.ID) {
        for group in groups.indices {
            guard let index = groups[group].exercises.firstIndex(where: { $0.id == exerciseID }) else { continue }
            groups[group].exercises[index].goal = goal
        }
    }

    static let maxTitleLength = 40

    /// Why a title can't be saved.
    enum TitleProblem: Equatable {
        case missing
        case tooLong
        case duplicate

        /// One line for the user.
        var message: String {
            switch self {
            case .missing: "Give the template a title"
            case .tooLong: "Use \(TemplateDraft.maxTitleLength) characters or fewer"
            case .duplicate: "A template with this name exists"
            }
        }
    }

    /// What is wrong with the title, or nil if it can be saved. Upper and lower case count as the
    /// same name, and so do spaces around it.
    func titleProblem(existingTitles: [String]) -> TitleProblem? {
        let title = trimmedTitle
        if title.isEmpty { return .missing }
        if title.count > Self.maxTitleLength { return .tooLong }
        let isTaken = existingTitles.contains {
            $0.trimmed.localizedCaseInsensitiveCompare(title) == .orderedSame
        }
        return isTaken ? .duplicate : nil
    }
}

extension TemplateDraft {
    /// A copy of a saved template to edit. The template itself doesn't change until it is saved.
    init(_ template: WorkoutTemplate) {
        title = template.title
        groups = template.orderedGroups.map { group in
            Group(
                title: group.title,
                note: group.note,
                exercises: group.orderedExercises.compactMap { exercise in
                    // The app never deletes exercises, so there always is one.
                    guard let definition = exercise.exerciseDef else { return nil }
                    return Exercise(
                        definition: definition,
                        goal: Goal(
                            sets: exercise.goalSets, reps: exercise.goalReps,
                            weight: exercise.goalWeight, isBodyweight: exercise.isBodyweight
                        ),
                        choice: Choice(id: exercise.choiceID, pick: exercise.choicePick)
                    )
                }
            )
        }
    }

    /// A copy of a workout's groups, exercises and goals to rearrange while it is being logged.
    /// The workout doesn't change until `GymStore.updatePlan(of:to:)`.
    init(_ session: Session) {
        title = session.title
        groups = session.orderedGroups.map { group in
            Group(
                title: group.title,
                note: group.note,
                exercises: group.orderedExercises.compactMap { exercise in
                    guard let definition = exercise.exerciseDef else { return nil }
                    return Exercise(
                        definition: definition,
                        goal: Goal(
                            sets: exercise.goalSets, reps: exercise.goalReps,
                            weight: exercise.goalWeight, isBodyweight: exercise.isBodyweight
                        ),
                        source: exercise.persistentModelID,
                        loggedSets: exercise.sets.count,
                        choice: Choice(id: exercise.choiceID, pick: exercise.choicePick)
                    )
                },
                source: group.persistentModelID
            )
        }
    }

    /// A new template's copy of a past workout's groups, exercises and goals (10.4b), titled like
    /// the workout, with a number after it if that title is taken. Notes and sets stay behind.
    init(templateFrom session: Session, existingTitles: [String]) {
        self.init(session)
        title = Self.unusedTitle(session.title, existingTitles: existingTitles)
        for index in groups.indices {
            groups[index].source = nil
            for item in groups[index].exercises.indices {
                groups[index].exercises[item].source = nil
                groups[index].exercises[item].loggedSets = 0
            }
        }
    }

    /// "PUSH", or "PUSH 2" when that is taken, ignoring case.
    static func unusedTitle(_ title: String, existingTitles: [String]) -> String {
        let taken = Set(existingTitles.map { $0.trimmed.lowercased() })
        let base = String(title.trimmed.prefix(maxTitleLength - 3))
        guard taken.contains(title.trimmed.lowercased()) else { return title.trimmed }
        var number = 2
        while taken.contains("\(base) \(number)".lowercased()) { number += 1 }
        return "\(base) \(number)"
    }

    /// The exercises with logged sets that are no longer in `self`, compared with `original`.
    func removedExercisesWithSets(since original: TemplateDraft) -> [Exercise] {
        let kept = Set(groups.flatMap(\.exercises).compactMap(\.source))
        return original.groups.flatMap(\.exercises).filter {
            $0.loggedSets > 0 && !($0.source.map(kept.contains) ?? true)
        }
    }

    /// A part of the template that needs fixing before it can be saved.
    enum Part: Equatable {
        case title
        case group(Group.ID)
        case exercise(Exercise.ID)
        /// There are no groups.
        case groups
    }

    static let noGroupsMessage = "Add at least one group"
    static let missingGoalMessage = "Set a weight or bodyweight"

    /// The topmost part that needs fixing, or nil if the template can be saved.
    func firstPartToFix(existingTitles: [String]) -> Part? {
        if titleProblem(existingTitles: existingTitles) != nil { return .title }
        if groups.isEmpty { return .groups }
        for group in groups {
            if !group.problems.isEmpty { return .group(group.id) }
            if let exercise = group.exercises.first(where: { !$0.goal.isComplete }) { return .exercise(exercise.id) }
        }
        return nil
    }

    /// The groups and exercises in it now.
    var partIDs: Set<UUID> {
        Set(groups.flatMap { [$0.id] + $0.exercises.map(\.id) })
    }

    /// Why a group can't be saved.
    enum GroupProblem: Equatable {
        case missingTitle
        case titleTooLong
        case noteTooLong
        case noExercises

        /// Something left out, rather than something typed wrong.
        var isMissing: Bool { self == .missingTitle || self == .noExercises }

        /// One line for the user.
        var message: String {
            switch self {
            case .missingTitle: "Give the group a title"
            case .titleTooLong: "Use \(Group.maxTitleLength) characters or fewer for the title"
            case .noteTooLong: "Use \(Group.maxNoteLength) characters or fewer for the note"
            case .noExercises: "Add at least one exercise"
            }
        }
    }

    /// One exercise in a group. It points at the library's exercise, so it always has its name.
    struct Exercise: Identifiable, Equatable {
        let id = UUID()
        let definition: ExerciseDef
        var goal = Goal()
        /// The workout exercise it was copied from, when editing a workout's plan.
        var source: PersistentIdentifier?
        /// How many sets were logged for it, when editing a workout's plan.
        var loggedSets = 0
        /// The "Pick N" slot it is an option in. Nil for an ordinary exercise.
        var choice: Choice?
    }

    /// What to aim for: sets × reps @ weight, or bodyweight.
    struct Goal: Equatable {
        static let setsRange = 1...10
        static let repsRange = 1...100
        static let weightRange = 0.0...1000.0
        static let weightStep = 2.5

        var sets = 3
        var reps = 10
        /// In pounds. Nil until it is set. Kept when switching to bodyweight, in case the user
        /// switches back.
        var weight: Double?
        var isBodyweight = false

        /// Sets and reps always have a value, so only the weight can be missing.
        var isComplete: Bool { isBodyweight || weight != nil }

        /// "3 × 10 @ 135 lb", "3 × 10 @ BW", or "3 × 10, no weight yet".
        var text: String {
            let load = isBodyweight ? WeightText.bodyweight : weight.map { WeightText.pounds($0) }
            return "\(sets) × \(reps)" + (load.map { " @ \($0)" } ?? ", no weight yet")
        }
    }

    /// A block of exercises, such as CHEST.
    struct Group: Identifiable, Equatable {
        let id = UUID()
        /// Exactly what was typed.
        var title = ""
        /// Optional. Exactly what was typed.
        var note = ""
        /// In the order they are shown.
        var exercises: [Exercise] = []
        /// The workout group it was copied from, when editing a workout's plan.
        var source: PersistentIdentifier?

        static let maxTitleLength = 24
        static let maxNoteLength = 200

        var trimmedTitle: String { title.trimmed }
        var trimmedNote: String { note.trimmed }

        /// What to tell the user about this group, or nil if all is well. What is still missing is
        /// only named for the groups and exercises in `checked`: those there when Save was tapped.
        func message(checked: Set<UUID>) -> String? {
            let isChecked = checked.contains(id)
            if let problem = problems.first(where: { isChecked || !$0.isMissing }) { return problem.message }
            let lacksGoal = exercises.contains { checked.contains($0.id) && !$0.goal.isComplete }
            return lacksGoal ? TemplateDraft.missingGoalMessage : nil
        }

        /// Everything wrong with the group itself, the first to fix first. Its exercises' goals are
        /// separate: see `Goal.isComplete`.
        var problems: [GroupProblem] {
            var problems: [GroupProblem] = []
            if trimmedTitle.isEmpty { problems.append(.missingTitle) }
            if trimmedTitle.count > Self.maxTitleLength { problems.append(.titleTooLong) }
            if trimmedNote.count > Self.maxNoteLength { problems.append(.noteTooLong) }
            if exercises.isEmpty { problems.append(.noExercises) }
            return problems
        }
    }
}
