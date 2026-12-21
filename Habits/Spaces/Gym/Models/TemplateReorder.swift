import CoreGraphics
import Foundation

extension TemplateDraft {
    /// A place between two exercises of a group, or before the first or after the last one.
    struct ExerciseGap: Equatable {
        let group: Group.ID
        /// How many exercises of the group are above it.
        let index: Int
    }

    /// Moves an exercise to a gap in its own group or another one.
    mutating func moveExercise(_ id: Exercise.ID, to gap: ExerciseGap) {
        guard let from = position(of: id), let target = groups.firstIndex(where: { $0.id == gap.group }) else { return }
        let exercise = groups[from.group].exercises.remove(at: from.index)
        // Taking it out moved the gaps below it up by one.
        let index = from.group == target && from.index < gap.index ? gap.index - 1 : gap.index
        groups[target].exercises.insert(exercise, at: min(index, groups[target].exercises.count))
        normalizeChoices()
    }

    /// Moves a group to the gap with `gap` groups above it.
    mutating func moveGroup(_ id: Group.ID, to gap: Int) {
        guard let from = groups.firstIndex(where: { $0.id == id }) else { return }
        let group = groups.remove(at: from)
        groups.insert(group, at: min(from < gap ? gap - 1 : gap, groups.count))
    }

    /// Where an exercise goes when it moves one place up or down: past the end of its group, into
    /// the next one. Nil at the very top or bottom.
    func gap(movingExercise id: Exercise.ID, up upward: Bool) -> ExerciseGap? {
        guard let from = position(of: id) else { return nil }
        let group = groups[from.group]
        if upward {
            if from.index > 0 { return ExerciseGap(group: group.id, index: from.index - 1) }
            guard from.group > 0 else { return nil }
            let above = groups[from.group - 1]
            return ExerciseGap(group: above.id, index: above.exercises.count)
        }
        if from.index < group.exercises.count - 1 { return ExerciseGap(group: group.id, index: from.index + 2) }
        guard from.group < groups.count - 1 else { return nil }
        return ExerciseGap(group: groups[from.group + 1].id, index: 0)
    }

    /// Where a group goes when it moves one place up or down. Nil at the top or bottom.
    func gap(movingGroup id: Group.ID, up upward: Bool) -> Int? {
        guard let from = groups.firstIndex(where: { $0.id == id }) else { return nil }
        if upward { return from > 0 ? from - 1 : nil }
        return from < groups.count - 1 ? from + 2 : nil
    }

    private func position(of id: Exercise.ID) -> (group: Int, index: Int)? {
        for group in groups.indices {
            if let index = groups[group].exercises.firstIndex(where: { $0.id == id }) { return (group, index) }
        }
        return nil
    }
}

/// Where the groups and exercises are on screen, top to bottom, to find the gap under a finger.
struct TemplateReorderLayout {
    struct Group {
        let id: TemplateDraft.Group.ID
        let frame: CGRect
        let exercises: [CGRect]
        /// Where a new last exercise would start.
        let exercisesEnd: CGFloat
    }

    let groups: [Group]
    /// The space between two groups.
    let groupSpacing: CGFloat

    /// The gap in the group at or nearest to `y`, and the height to draw its line at.
    func exerciseGap(at y: CGFloat) -> (gap: TemplateDraft.ExerciseGap, lineY: CGFloat)? {
        func distance(_ group: Group) -> CGFloat { max(group.frame.minY - y, y - group.frame.maxY, 0) }
        guard let group = groups.min(by: { distance($0) < distance($1) }) else { return nil }
        let index = group.exercises.filter { $0.midY < y }.count
        let lineY = index < group.exercises.count ? group.exercises[index].minY : group.exercisesEnd
        return (TemplateDraft.ExerciseGap(group: group.id, index: index), lineY)
    }

    /// The gap between groups nearest to `y`, and the height to draw its line at.
    func groupGap(at y: CGFloat) -> (gap: Int, lineY: CGFloat)? {
        guard let last = groups.last else { return nil }
        let gap = groups.filter { $0.frame.midY < y }.count
        let lineY = gap < groups.count ? groups[gap].frame.minY - groupSpacing / 2 : last.frame.maxY + groupSpacing / 2
        return (gap, lineY)
    }
}
