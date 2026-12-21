import Foundation
import SwiftData
import Testing

@testable import Habits

/// A plain exercise for `ChoicePlan`.
private struct Item: ChoiceMember {
    var choiceID: UUID?
    var choicePick = 0
    var goalSets = 3
    var setsDone = 0
}

/// "Pick N of M" choice slots: options in a group of which only N are done.
@MainActor
struct ChoiceSlotTests {
    private let slot = UUID()

    /// Press 4 sets, then pick 1 of Pulls, Flys, Face Pulls at 3 sets each.
    private func items(pick: Int = 1, done: [Int] = [0, 0, 0, 0]) -> [Item] {
        [Item(goalSets: 4, setsDone: done[0])]
            + (1...3).map { Item(choiceID: slot, choicePick: pick, setsDone: done[$0]) }
    }

    // MARK: - ChoicePlan

    @Test func onlyNOptionsCountTowardThePlan() {
        #expect(ChoicePlan.setsPlanned(items()) == 7)
        #expect(ChoicePlan.setsPlanned(items(pick: 2)) == 10)
        #expect(ChoicePlan.countedIndices(items()) == [0, 1])
    }

    @Test func theOptionStartedIsTheOneThatCounts() {
        let started = items(done: [0, 0, 2, 0])
        #expect(ChoicePlan.countedIndices(started) == [0, 2])
        #expect(ChoicePlan.setsRemaining(started) == 4 + 1)
    }

    @Test func doingAnExtraOptionStillCountsItsSets() {
        let both = items(done: [4, 3, 1, 0])
        #expect(ChoicePlan.countedIndices(both) == [0, 1, 2])
        #expect(ChoicePlan.setsRemaining(both) == 2)
    }

    @Test func unstartedOptionsAreSpareOnceNAreStarted() {
        let none = items()
        #expect(!ChoicePlan.isSpare(at: 2, in: none))
        let one = items(done: [0, 0, 1, 0])
        #expect(ChoicePlan.isSpare(at: 1, in: one) && ChoicePlan.isSpare(at: 3, in: one))
        #expect(!ChoicePlan.isSpare(at: 2, in: one) && !ChoicePlan.isSpare(at: 0, in: one))
        #expect(!ChoicePlan.isSpare(at: 3, in: items(pick: 2, done: [0, 0, 1, 0])))
    }

    @Test func slotPositionsForDrawing() {
        let ids = [nil, slot, slot, slot, nil]
        #expect(ChoicePlan.slot(at: 0, choiceIDs: ids) == nil)
        #expect(ChoicePlan.slot(at: 1, choiceIDs: ids) == .init(count: 3, isFirst: true, isLast: false))
        #expect(ChoicePlan.slot(at: 3, choiceIDs: ids) == .init(count: 3, isFirst: false, isLast: true))
    }

    // MARK: - Editor draft

    private func draft() -> (TemplateDraft, [ExerciseDef]) {
        let defs = ["Press", "Pulls", "Flys", "Face Pulls", "Dips"].map { ExerciseDef(movement: $0) }
        var draft = TemplateDraft(title: "SHOULDERS")
        let group = draft.addGroup()
        draft.groups[0].title = "DELTS"
        draft.addExercise(defs[0], to: group)
        draft.addExercise(defs[1], to: group)
        draft.addExercise(defs[4], to: group)
        return (draft, defs)
    }

    @Test func addingAnOptionMakesAPickOneSlotRightAfterIt() throws {
        var (draft, defs) = draft()
        let pulls = draft.groups[0].exercises[1]
        draft.setGoal(.init(sets: 4, reps: 12, weight: 30), for: pulls.id)
        draft.addOption(defs[2], alongside: pulls.id)
        draft.addOption(defs[3], alongside: pulls.id)

        let names = draft.groups[0].exercises.map(\.definition.movement)
        #expect(names == ["Press", "Pulls", "Flys", "Face Pulls", "Dips"])
        let choices = draft.groups[0].exercises.map(\.choice)
        let choice = try #require(choices[1])
        #expect(choice.pick == 1 && choices[2] == choice && choices[3] == choice)
        #expect(choices[0] == nil && choices[4] == nil)
        #expect(draft.groups[0].exercises[2].goal == .init(sets: 4, reps: 12))
    }

    @Test func pickStaysBelowTheNumberOfOptions() throws {
        var (draft, defs) = draft()
        let pulls = draft.groups[0].exercises[1]
        draft.addOption(defs[2], alongside: pulls.id)
        draft.addOption(defs[3], alongside: pulls.id)
        let id = try #require(draft.groups[0].exercises[1].choice?.id)
        draft.setPick(2, for: id)
        #expect(draft.groups[0].exercises[2].choice?.pick == 2)
        draft.setPick(5, for: id)
        #expect(draft.groups[0].exercises[2].choice?.pick == 2)

        draft.removeExercise(draft.groups[0].exercises[3].id)
        #expect(draft.groups[0].exercises[1].choice?.pick == 1)
        draft.removeExercise(draft.groups[0].exercises[2].id)
        #expect(draft.groups[0].exercises.allSatisfy { $0.choice == nil })
    }

    @Test func movingAnOptionAwayTakesItOutOfTheSlot() {
        var (draft, defs) = draft()
        let pulls = draft.groups[0].exercises[1]
        draft.addOption(defs[2], alongside: pulls.id)
        draft.addOption(defs[3], alongside: pulls.id)
        let faces = draft.groups[0].exercises[3]
        draft.moveExercise(faces.id, to: .init(group: draft.groups[0].id, index: 5))
        let exercises = draft.groups[0].exercises
        #expect(exercises.map(\.definition.movement) == ["Press", "Pulls", "Flys", "Dips", "Face Pulls"])
        #expect(exercises[4].choice == nil && exercises[1].choice != nil)
    }

    // MARK: - Store

    @Test func aWorkoutKeepsTheSlotAndPlansOnlyNOptions() throws {
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))
        var (draft, defs) = draft()
        defs.forEach(store.context.insert)
        draft.addOption(defs[2], alongside: draft.groups[0].exercises[1].id)
        for exercise in draft.groups[0].exercises {
            draft.setGoal(.init(sets: 3, reps: 10, weight: 20), for: exercise.id)
        }
        let template = try store.createTemplate(from: draft)
        let reopened = TemplateDraft(template)
        #expect(reopened.groups[0].exercises.map { $0.choice?.pick } == [nil, 1, 1, nil])

        let session = try store.startSession(from: template)
        #expect(session.setsPlanned == 9)
        #expect(SessionDetail(session).setsRemaining == 9)
        #expect(session.planChanges.isEmpty)

        let flys = try #require(session.orderedGroups[0].orderedExercises.first { $0.exerciseDef?.movement == "Flys" })
        try store.logNextSet(on: flys, reps: 10, weight: 20)
        #expect(SessionDetail(session).setsRemaining == 8)
        let pulls = session.orderedGroups[0].orderedExercises[1]
        #expect(ChoicePlan.isSpare(at: 1, in: session.orderedGroups[0].orderedExercises))
        #expect(pulls.exerciseDef?.movement == "Pulls")
    }

    @Test func changingTheSlotInAWorkoutIsAPlanChange() throws {
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))
        var (draft, defs) = draft()
        defs.forEach(store.context.insert)
        for exercise in draft.groups[0].exercises {
            draft.setGoal(.init(sets: 3, reps: 10, weight: 20), for: exercise.id)
        }
        let template = try store.createTemplate(from: draft)
        let session = try store.startSession(from: template)

        var plan = TemplateDraft(session)
        plan.addOption(defs[2], alongside: plan.groups[0].exercises[1].id)
        plan.setGoal(.init(sets: 3, reps: 10, weight: 20), for: plan.groups[0].exercises[2].id)
        try store.updatePlan(of: session, to: plan)
        #expect(session.planChanges.contains(.changedChoices(group: "DELTS")))

        try store.updateTemplate(from: session)
        #expect(TemplateDraft(template).groups[0].exercises.compactMap(\.choice).count == 2)
    }
}
