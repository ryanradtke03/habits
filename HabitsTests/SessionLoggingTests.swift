import Foundation
import SwiftData
import Testing

@testable import Habits

/// What changes on a workout while it is being logged.
@MainActor
struct SessionLoggingTests {
    let context: ModelContext
    let store: GymStore
    let session: Session
    private let start = Date(timeIntervalSince1970: 1_000_000)

    /// PUSH. CHEST: Bench Press 4 × 8 @ 185, Cable Fly 3 × 12 @ 30. TRI: Dips 3 × 10 @ BW.
    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
        let template = WorkoutTemplate(title: "PUSH")
        context.insert(template)
        let chest = TemplateGroup(title: "CHEST", note: "Slow", order: 0)
        let tri = TemplateGroup(title: "TRI", order: 1)
        template.groups = [chest, tri]
        chest.exercises = [
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Bench Press"), goalSets: 4, goalReps: 8, goalWeight: 185, order: 0),
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Cable Fly"), goalSets: 3, goalReps: 12, goalWeight: 30, order: 1),
        ]
        tri.exercises = [
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Dips"), goalSets: 3, goalReps: 10, isBodyweight: true, order: 0)
        ]
        try store.save()
        session = try store.startSession(from: template, at: start)
    }

    private func exercise(_ movement: String) throws -> SessionExercise {
        try #require(session.groups.flatMap(\.exercises).first { $0.exerciseDef?.movement == movement })
    }

    private func log(_ count: Int, on exercise: SessionExercise) throws {
        for number in 1...count {
            try store.logNextSet(
                on: exercise, reps: 10 - number, weight: 180, at: start.addingTimeInterval(Double(number) * 60))
        }
    }

    // MARK: - Logging

    @Test func loggingASetSavesItAndUpdatesTheTotals() throws {
        let bench = try exercise("Bench Press")
        try store.logNextSet(on: bench, reps: 8, weight: 185, at: start.addingTimeInterval(60))
        try store.logNextSet(on: bench, reps: 6, weight: 190, at: start.addingTimeInterval(120))

        let detail = SessionDetail.Exercise(bench)
        #expect(detail.sets.map(\.text) == ["8 × 185 lb", "6 × 190 lb"])
        #expect(detail.sets.map(\.loggedAt) == [60, 120].map { start.addingTimeInterval($0) })
        let totals = ExerciseTotals(detail)
        #expect(totals.progressText == "2 of 4 sets")
        #expect(totals.totalReps == 14)
        #expect(totals.topWeight == 190)
        #expect(!context.hasChanges)
    }

    @Test func loggingPastTheGoalIsAllowed() throws {
        let fly = try exercise("Cable Fly")
        try log(4, on: fly)
        #expect(ExerciseTotals(SessionDetail.Exercise(fly)).progressText == "4 of 3 sets")
        #expect(SetPrefill(for: fly).source == .previousSet(4))
    }

    @Test func bodyweightSetsNeverHaveAWeight() throws {
        let set = try store.logNextSet(on: try exercise("Dips"), reps: 10, weight: 45)
        #expect(set.isBodyweight)
        #expect(set.weight == nil)
    }

    @Test func zeroPoundsMeansNoWeight() throws {
        let set = try store.logNextSet(on: try exercise("Cable Fly"), reps: 10, weight: 0)
        #expect(set.weight == nil)
        #expect(!set.isBodyweight)
    }

    // MARK: - Notes and changes

    @Test func aSetCanBeLoggedWithANote() throws {
        let set = try store.logNextSet(on: try exercise("Bench Press"), reps: 8, weight: 185, note: "  Paused \n")
        #expect(set.note == "Paused")
    }

    @Test func notesSaveTrimmedOnEveryLevel() throws {
        let bench = try exercise("Bench Press")
        let set = try store.logNextSet(on: bench, reps: 8, weight: 185)
        let chest = try #require(bench.group)

        try store.setNote(" Elbows in ", on: set)
        try store.setNote("Belt on", on: bench)
        try store.setNote("Fast ", on: chest)
        try store.setNote("Tired", on: session)

        #expect([set.note, bench.note, chest.note, session.note] == ["Elbows in", "Belt on", "Fast", "Tired"])
        #expect(!context.hasChanges)
        let detail = SessionDetail(session)
        #expect(detail.groups[0].note == "Fast")
        #expect(detail.groups[0].exercises[0].sets[0].note == "Elbows in")
    }

    @Test func theWorkoutNoteKeepsItsLinesAndSavesAsItIsTyped() throws {
        for typed in ["G", "Good", "Good\n", "Good\nsleep "] {
            try store.setNote(typed, on: session)
            #expect(!context.hasChanges)
        }
        #expect(session.note == "Good\nsleep")
        #expect(SessionDetail(session).note == "Good\nsleep")
    }

    @Test func notesNeverChangeTheTemplate() throws {
        try store.setNote("Changed", on: try #require(try exercise("Bench Press").group))
        #expect(session.template?.orderedGroups.map(\.note) == ["Slow", ""])
    }

    @Test func changingASetKeepsItsTimeAndBodyweight() throws {
        let bench = try exercise("Bench Press")
        let set = try store.logNextSet(on: bench, reps: 8, weight: 185, at: start)
        try store.update(set, reps: 6, weight: 190)
        #expect(SessionDetail.Exercise(bench).sets.map(\.text) == ["6 × 190 lb"])
        #expect(set.loggedAt == start)

        try store.update(set, reps: 6, weight: 0)
        #expect(set.weight == nil)

        let dip = try store.logNextSet(on: try exercise("Dips"), reps: 10, weight: nil)
        try store.update(dip, reps: 12, weight: 25)
        #expect(dip.weight == nil)
        #expect(dip.reps == 12)
        #expect(!context.hasChanges)
    }

    @Test func deletingASetRenumbersTheRestAndUpdatesTotals() throws {
        let bench = try exercise("Bench Press")
        try log(3, on: bench)
        let second = try #require(bench.orderedSets.dropFirst().first)

        try store.delete(second)

        let detail = SessionDetail.Exercise(bench)
        #expect(detail.sets.map(\.reps) == [9, 7])
        #expect(ExerciseTotals(detail).progressText == "2 of 4 sets")
        #expect(ExerciseTotals(detail).totalReps == 16)
        #expect(SetPrefill(for: bench).source == .previousSet(2))
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 2)
    }

    @Test func aSavedSetCanBeFoundAgainByItsID() throws {
        let id = try store.logNextSet(on: try exercise("Bench Press"), reps: 8, weight: 185).persistentModelID
        // A fresh context holds nothing yet, like a screen that only kept the ID.
        let other = GymStore(context: ModelContext(context.container))
        let set: SetEntry? = other.model(id)
        #expect(set?.reps == 8)
        try other.delete(try #require(set))
        #expect((other.model(id) as SetEntry?) == nil)
    }
}
