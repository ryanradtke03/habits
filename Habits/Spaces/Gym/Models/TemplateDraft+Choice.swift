import Foundation

/// "Pick N" choice slots in the editor: a run of exercises in one group, of which N are done.
extension TemplateDraft {
    /// One choice slot that an exercise belongs to.
    struct Choice: Equatable {
        let id: UUID
        /// How many of its exercises to do, from 1 to one less than how many it has.
        var pick: Int

        init(id: UUID = UUID(), pick: Int = 1) {
            self.id = id
            self.pick = pick
        }

        init?(id: UUID?, pick: Int) {
            guard let id else { return nil }
            self.init(id: id, pick: pick)
        }
    }

    /// Adds an exercise as another option next to `exerciseID`: to its slot, or into a new
    /// "pick 1" slot with it. The new option starts with the same sets and reps.
    mutating func addOption(_ definition: ExerciseDef, alongside exerciseID: Exercise.ID) {
        for group in groups.indices {
            var exercises = groups[group].exercises
            guard let index = exercises.firstIndex(where: { $0.id == exerciseID }) else { continue }
            let choice = exercises[index].choice ?? Choice()
            exercises[index].choice = choice
            var end = index
            while end + 1 < exercises.count, exercises[end + 1].choice?.id == choice.id { end += 1 }
            let anchor = exercises[index].goal
            var option = Exercise(definition: definition)
            option.goal = Goal(sets: anchor.sets, reps: anchor.reps)
            option.choice = choice
            exercises.insert(option, at: end + 1)
            groups[group].exercises = exercises
            return
        }
    }

    /// Sets how many of a slot's exercises to do.
    mutating func setPick(_ pick: Int, for choiceID: UUID) {
        for group in groups.indices {
            for index in groups[group].exercises.indices where groups[group].exercises[index].choice?.id == choiceID {
                groups[group].exercises[index].choice?.pick = pick
            }
        }
        normalizeChoices()
    }

    /// Keeps every slot whole after a change: options moved away from their slot leave it, a slot
    /// with one option left becomes an ordinary exercise, and N stays below the number of options.
    mutating func normalizeChoices() {
        for group in groups.indices {
            var exercises = groups[group].exercises
            var finished: Set<UUID> = []
            var current: UUID?
            for index in exercises.indices {
                var id = exercises[index].choice?.id
                if let found = id, finished.contains(found) {
                    exercises[index].choice = nil
                    id = nil
                }
                if current != id {
                    if let current { finished.insert(current) }
                    current = id
                }
            }
            let counts = Dictionary(grouping: exercises.compactMap { $0.choice?.id }, by: { $0 }).mapValues(\.count)
            for index in exercises.indices {
                guard let choice = exercises[index].choice else { continue }
                let count = counts[choice.id] ?? 0
                if count < 2 {
                    exercises[index].choice = nil
                } else {
                    exercises[index].choice?.pick = min(max(1, choice.pick), count - 1)
                }
            }
            groups[group].exercises = exercises
        }
    }
}
