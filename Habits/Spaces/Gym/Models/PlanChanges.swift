import Foundation
import SwiftData

/// The groups, exercises and goals of a template or a workout, in order, as plain values.
///
/// A workout starts as a copy of its template, so comparing the two shows what was changed during
/// it: that is how the changes are recorded, with nothing extra stored.
struct WorkoutPlan: Equatable {
    struct Exercise: Equatable {
        /// The library exercise. The same one can be in a plan more than once.
        let definition: PersistentIdentifier
        let name: String
        let goal: TemplateDraft.Goal
    }

    struct Group: Equatable {
        let title: String
        let exercises: [Exercise]
        /// Its "Pick N" slots: how many to pick, and of which library exercises.
        var choices: [Choice] = []
    }

    struct Choice: Equatable {
        let pick: Int
        let definitions: [PersistentIdentifier]
    }

    var groups: [Group]

    init(groups: [Group]) {
        self.groups = groups
    }

    init(_ template: WorkoutTemplate) {
        groups = template.orderedGroups.map { group in
            Group(
                title: group.title,
                exercises: group.orderedExercises.compactMap {
                    Exercise($0.exerciseDef, $0.goalSets, $0.goalReps, $0.goalWeight, $0.isBodyweight)
                },
                choices: Self.choices(group.orderedExercises.map { ($0.choiceID, $0.choicePick, $0.exerciseDef) }))
        }
    }

    init(_ session: Session) {
        groups = session.orderedGroups.map { group in
            Group(
                title: group.title,
                exercises: group.orderedExercises.compactMap {
                    Exercise($0.exerciseDef, $0.goalSets, $0.goalReps, $0.goalWeight, $0.isBodyweight)
                },
                choices: Self.choices(group.orderedExercises.map { ($0.choiceID, $0.choicePick, $0.exerciseDef) }))
        }
    }

    /// A group's slots in order, from each exercise's slot ID, N and library exercise.
    private static func choices(_ exercises: [(id: UUID?, pick: Int, definition: ExerciseDef?)]) -> [Choice] {
        var order: [UUID] = []
        var members: [UUID: (pick: Int, definitions: [PersistentIdentifier])] = [:]
        for exercise in exercises {
            guard let id = exercise.id, let definition = exercise.definition else { continue }
            if members[id] == nil { order.append(id) }
            members[id, default: (exercise.pick, [])].definitions.append(definition.persistentModelID)
        }
        return order.compactMap { id in members[id].map { Choice(pick: $0.pick, definitions: $0.definitions) } }
    }
}

extension WorkoutPlan.Exercise {
    fileprivate init?(_ definition: ExerciseDef?, _ sets: Int, _ reps: Int, _ weight: Double?, _ isBodyweight: Bool) {
        // The app never deletes exercises from the library, so there always is one.
        guard let definition else { return nil }
        self.definition = definition.persistentModelID
        name = definition.displayName
        // A bodyweight goal has no weight, whatever was kept for switching back.
        goal = TemplateDraft.Goal(
            sets: sets, reps: reps, weight: isBodyweight ? nil : weight, isBodyweight: isBodyweight)
    }
}

/// One difference between a template and a workout, in words for the "Update template?" prompt.
enum PlanChange: Equatable {
    /// A group that is new, with the names of the exercises new in it.
    case addedGroup(String, exercises: [String])
    case removedGroup(String)
    case addedExercise(String, group: String)
    case removedExercise(String, group: String)
    case movedExercise(String, from: String, into: String)
    /// The exercises that stayed in this group are in another order.
    case reorderedExercises(group: String)
    case reorderedGroups
    case changedGoal(String, goal: TemplateDraft.Goal)
    /// Its "Pick N" slots changed.
    case changedChoices(group: String)

    /// "Added Dips to TRI".
    var text: String {
        switch self {
        case .addedGroup(let group, let exercises):
            exercises.isEmpty
                ? "Added group \(group)" : "Added group \(group) with \(exercises.formatted(.list(type: .and)))"
        case .removedGroup(let group): "Removed group \(group)"
        case .addedExercise(let name, let group): "Added \(name) to \(group)"
        case .removedExercise(let name, let group): "Removed \(name) from \(group)"
        case .movedExercise(let name, let from, let into): "Moved \(name) from \(from) to \(into)"
        case .reorderedExercises(let group): "Reordered exercises in \(group)"
        case .reorderedGroups: "Reordered groups"
        case .changedGoal(let name, let goal): "Changed \(name) goal to \(goal.text)"
        case .changedChoices(let group): "Changed the choices in \(group)"
        }
    }
}

extension WorkoutPlan {
    /// What would have to change to turn this plan into `other`: groups and exercises added,
    /// removed, moved or reordered, and goals changed. Empty when they are the same.
    ///
    /// Groups are matched by title, ignoring case, and exercises by their library exercise, first
    /// within their own group and then anywhere, so an exercise that moved is not counted as removed
    /// and added again.
    func changes(to other: WorkoutPlan) -> [PlanChange] {
        let groupMatch = matchGroups(with: other)
        let exerciseMatch = matchExercises(with: other, groupMatch: groupMatch)
        var changes: [PlanChange] = []

        for newGroup in other.groups.indices {
            changes += self.changes(in: newGroup, of: other, groupMatch: groupMatch, exerciseMatch: exerciseMatch)
        }

        let paired = Set(exerciseMatch.values)
        for (oldGroup, group) in groups.enumerated() {
            guard groupMatch.values.contains(oldGroup) else {
                changes.append(.removedGroup(group.title))
                continue
            }
            for (index, exercise) in group.exercises.enumerated() where !paired.contains(Place(oldGroup, index)) {
                changes.append(.removedExercise(exercise.name, group: group.title))
            }
        }

        let groupOrder = other.groups.indices.compactMap { groupMatch[$0] }
        if groupOrder != groupOrder.sorted() { changes.append(.reorderedGroups) }
        return changes
    }

    /// What changed in one group of `other`: it is new, or exercises were added, moved in,
    /// reordered or given another goal.
    private func changes(
        in newGroup: Int, of other: WorkoutPlan, groupMatch: [Int: Int], exerciseMatch: [Place: Place]
    ) -> [PlanChange] {
        let group = other.groups[newGroup]
        var changes: [PlanChange] = []
        let oldGroup = groupMatch[newGroup]
        var added: [String] = []
        var stayed: [Int] = []
        var inGroup: [PlanChange] = []
        for (index, exercise) in group.exercises.enumerated() {
            guard let old = exerciseMatch[Place(newGroup, index)] else {
                if oldGroup == nil {
                    added.append(exercise.name)
                } else {
                    inGroup.append(.addedExercise(exercise.name, group: group.title))
                }
                continue
            }
            if old.group == oldGroup {
                stayed.append(old.index)
            } else {
                inGroup.append(.movedExercise(exercise.name, from: groups[old.group].title, into: group.title))
            }
            if groups[old.group].exercises[old.index].goal != exercise.goal {
                inGroup.append(.changedGoal(exercise.name, goal: exercise.goal))
            }
        }
        if oldGroup == nil { changes.append(.addedGroup(group.title, exercises: added)) }
        if let oldGroup, groups[oldGroup].choices != group.choices {
            inGroup.append(.changedChoices(group: group.title))
        }
        changes += inGroup
        if stayed != stayed.sorted() { changes.append(.reorderedExercises(group: group.title)) }
        return changes
    }

    /// A group's place in a plan, and an exercise's place in that group.
    private struct Place: Hashable {
        let group: Int
        let index: Int

        init(_ group: Int, _ index: Int) {
            self.group = group
            self.index = index
        }
    }

    /// For each group of `other`, the group of this plan with the same title, if any. The first
    /// "CHEST" matches the first "CHEST", the second the second.
    private func matchGroups(with other: WorkoutPlan) -> [Int: Int] {
        var unmatched = Array(groups.indices)
        var match: [Int: Int] = [:]
        for (newGroup, group) in other.groups.enumerated() {
            let key = group.title.trimmed.lowercased()
            guard let found = unmatched.firstIndex(where: { groups[$0].title.trimmed.lowercased() == key }) else {
                continue
            }
            match[newGroup] = unmatched.remove(at: found)
        }
        return match
    }

    /// For each exercise of `other`, where the same exercise was in this plan: in the matching group
    /// if it is there, else anywhere not taken.
    private func matchExercises(with other: WorkoutPlan, groupMatch: [Int: Int]) -> [Place: Place] {
        var unmatched = groups.indices.flatMap { group in groups[group].exercises.indices.map { Place(group, $0) } }
        var match: [Place: Place] = [:]

        func take(_ place: Place, where isWanted: (Place) -> Bool) {
            let definition = other.groups[place.group].exercises[place.index].definition
            guard
                let found = unmatched.firstIndex(where: {
                    isWanted($0) && groups[$0.group].exercises[$0.index].definition == definition
                })
            else { return }
            match[place] = unmatched.remove(at: found)
        }

        let places = other.groups.indices.flatMap { group in
            other.groups[group].exercises.indices.map { Place(group, $0) }
        }
        for place in places {
            guard let oldGroup = groupMatch[place.group] else { continue }
            take(place) { $0.group == oldGroup }
        }
        for place in places where match[place] == nil {
            take(place) { _ in true }
        }
        return match
    }
}

extension Session {
    /// How the workout's groups, exercises and goals differ from its template now: what "Update
    /// template" would write. Empty when it has no template any more.
    var planChanges: [PlanChange] {
        guard let template else { return [] }
        return WorkoutPlan(template).changes(to: WorkoutPlan(self))
    }
}
