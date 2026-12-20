import CoreGraphics
import Testing

@testable import Habits

@MainActor
struct TemplateReorderTests {
    /// CHEST: Bench, Fly, Dips. TRI: Pushdown. EMPTY: nothing.
    private let draft: TemplateDraft

    init() {
        var draft = TemplateDraft()
        for (title, movements) in [("CHEST", ["Bench", "Fly", "Dips"]), ("TRI", ["Pushdown"]), ("EMPTY", [])] {
            let group = draft.addGroup()
            draft.groups[draft.groups.count - 1].title = title
            for movement in movements { draft.addExercise(ExerciseDef(movement: movement), to: group) }
        }
        self.draft = draft
    }

    private func names(_ draft: TemplateDraft) -> [[String]] {
        draft.groups.map { $0.exercises.map(\.definition.movement) }
    }

    /// The exercises after moving one of CHEST's to a gap.
    private func moving(_ exercise: Int, to index: Int, in group: Int) -> [[String]] {
        var draft = draft
        let gap = TemplateDraft.ExerciseGap(group: draft.groups[group].id, index: index)
        draft.moveExercise(draft.groups[0].exercises[exercise].id, to: gap)
        return names(draft)
    }

    @Test func movesAnExerciseWithinItsGroup() {
        #expect(moving(0, to: 2, in: 0)[0] == ["Fly", "Bench", "Dips"])
        #expect(moving(0, to: 3, in: 0)[0] == ["Fly", "Dips", "Bench"])
        #expect(moving(2, to: 0, in: 0)[0] == ["Dips", "Bench", "Fly"])
    }

    @Test func theGapsAroundAnExerciseLeaveItInPlace() {
        #expect(moving(1, to: 1, in: 0) == names(draft))
        #expect(moving(1, to: 2, in: 0) == names(draft))
    }

    @Test func movesAnExerciseToAnotherGroupWithItsGoal() {
        #expect(moving(1, to: 0, in: 1) == [["Bench", "Dips"], ["Fly", "Pushdown"], []])
        #expect(moving(1, to: 1, in: 1) == [["Bench", "Dips"], ["Pushdown", "Fly"], []])
        #expect(moving(1, to: 0, in: 2) == [["Bench", "Dips"], ["Pushdown"], ["Fly"]])

        var draft = draft
        let fly = draft.groups[0].exercises[1].id
        draft.setGoal(TemplateDraft.Goal(sets: 5, reps: 5, weight: 45), for: fly)
        draft.moveExercise(fly, to: .init(group: draft.groups[1].id, index: 0))
        #expect(draft.groups[1].exercises[0].goal.text == "5 × 5 @ 45 lb")
    }

    @Test func movesAGroupWithItsExercises() {
        func titles(moving group: Int, to gap: Int) -> [String] {
            var draft = draft
            draft.moveGroup(draft.groups[group].id, to: gap)
            return draft.groups.map(\.title)
        }
        #expect(titles(moving: 0, to: 2) == ["TRI", "CHEST", "EMPTY"])
        #expect(titles(moving: 0, to: 3) == ["TRI", "EMPTY", "CHEST"])
        #expect(titles(moving: 2, to: 0) == ["EMPTY", "CHEST", "TRI"])
        #expect(titles(moving: 1, to: 1) == ["CHEST", "TRI", "EMPTY"])
        #expect(titles(moving: 1, to: 2) == ["CHEST", "TRI", "EMPTY"])
    }

    @Test func steppingDownGoesThroughEveryGroupAndBackUp() throws {
        var draft = draft
        let dips = draft.groups[0].exercises[2].id
        var seen: [[[String]]] = []
        while let gap = draft.gap(movingExercise: dips, up: false) {
            draft.moveExercise(dips, to: gap)
            seen.append(names(draft))
        }
        #expect(
            seen == [
                [["Bench", "Fly"], ["Dips", "Pushdown"], []],
                [["Bench", "Fly"], ["Pushdown", "Dips"], []],
                [["Bench", "Fly"], ["Pushdown"], ["Dips"]],
            ])
        while let gap = draft.gap(movingExercise: dips, up: true) { draft.moveExercise(dips, to: gap) }
        #expect(names(draft) == [["Dips", "Bench", "Fly"], ["Pushdown"], []])
    }

    @Test func steppingAGroupStopsAtTheEnds() {
        #expect(draft.gap(movingGroup: draft.groups[0].id, up: true) == nil)
        #expect(draft.gap(movingGroup: draft.groups[0].id, up: false) == 2)
        #expect(draft.gap(movingGroup: draft.groups[2].id, up: true) == 1)
        #expect(draft.gap(movingGroup: draft.groups[2].id, up: false) == nil)
    }

    // MARK: - Finding the gap under a finger

    /// Two groups of 100 pt, 20 pt apart: rows at 40 and 60 in the first, none in the second.
    private var layout: TemplateReorderLayout {
        func rect(_ y: CGFloat, _ height: CGFloat) -> CGRect { CGRect(x: 0, y: y, width: 300, height: height) }
        return TemplateReorderLayout(
            groups: [
                .init(
                    id: draft.groups[0].id, frame: rect(0, 100),
                    exercises: [rect(40, 20), rect(60, 20)], exercisesEnd: 80
                ),
                .init(id: draft.groups[1].id, frame: rect(120, 100), exercises: [], exercisesEnd: 200),
            ],
            groupSpacing: 20
        )
    }

    @Test func findsTheExerciseGapAndItsLine() throws {
        let first = draft.groups[0].id
        let expected: [(CGFloat, Int, CGFloat)] = [(-50, 0, 40), (49, 0, 40), (51, 1, 60), (71, 2, 80), (105, 2, 80)]
        for (y, index, lineY) in expected {
            let found = try #require(layout.exerciseGap(at: y))
            #expect(found.gap == .init(group: first, index: index), "at \(y)")
            #expect(found.lineY == lineY, "at \(y)")
        }
        let empty = try #require(layout.exerciseGap(at: 115))
        #expect(empty.gap == .init(group: draft.groups[1].id, index: 0))
        #expect(empty.lineY == 200)
    }

    @Test func findsTheGroupGapAndItsLine() throws {
        let expected: [(CGFloat, Int, CGFloat)] = [(10, 0, -10), (60, 1, 110), (160, 1, 110), (180, 2, 230)]
        for (y, gap, lineY) in expected {
            let found = try #require(layout.groupGap(at: y))
            #expect(found.gap == gap, "at \(y)")
            #expect(found.lineY == lineY, "at \(y)")
        }
    }
}
