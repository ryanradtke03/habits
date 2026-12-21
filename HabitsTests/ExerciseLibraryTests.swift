import Foundation
import SwiftData
import Testing

@testable import Habits

/// Managing the exercise library (M9): the list, rename, duplicates, merge and delete.
@MainActor
struct ExerciseLibraryTests {
    let context: ModelContext
    let store: GymStore
    let template: WorkoutTemplate
    let bench = ExerciseDef(movement: "Bench Press")
    let incline = ExerciseDef(movement: "Bench Press", variant: "Incline")
    let pressCopy = ExerciseDef(movement: "bench-press")
    let squat = ExerciseDef(movement: "Squat")
    let unused = ExerciseDef(movement: "Arnold Press")
    private let start = Date(timeIntervalSince1970: 1_797_010_200)

    /// PUSH: Bench Press and Incline. One finished workout of it, and one more with the copy
    /// "bench-press" (made by hand in a template-less way) and a set on it.
    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
        [bench, incline, pressCopy, squat, unused].forEach(context.insert)
        template = WorkoutTemplate(title: "PUSH")
        context.insert(template)
        let group = TemplateGroup(title: "CHEST", order: 0)
        template.groups = [group]
        group.exercises = [
            TemplateExercise(exerciseDef: bench, goalSets: 4, goalReps: 8, goalWeight: 185, order: 0),
            TemplateExercise(exerciseDef: incline, goalSets: 3, goalReps: 10, goalWeight: 60, order: 1),
        ]
        try store.save()
        let first = try store.startSession(from: template, at: start)
        try store.logSet(on: try #require(first.groups.first?.orderedExercises.first), reps: 8, weight: 185)
        try store.finish(first, at: start.addingTimeInterval(3600))
        let second = try store.startSession(from: template, at: start.addingTimeInterval(86_400))
        let copy = try store.addExercise(pressCopy, goal: .init(weight: 135), to: try #require(second.groups.first))
        try store.logSet(on: copy, reps: 5, weight: 135, note: "Heavy")
        try store.finish(second, at: start.addingTimeInterval(90_000))
    }

    // MARK: 9.1

    @Test func listIsAToZByMovementWithVariantsUnderEach() {
        let sections = ExerciseLibrary.sections(for: [squat, incline, unused, bench])
        #expect(sections.map(\.movement) == ["Arnold Press", "Bench Press", "Squat"])
        #expect(sections[1].exercises.map(\.listName) == ["Bench Press", "Bench Press – Incline"])
    }

    @Test func usageCountsWorkoutsAndTemplatesOnceEach() {
        let second = start.addingTimeInterval(86_400)
        #expect(ExerciseUsage(bench) == ExerciseUsage(sessions: 2, templates: 1, lastUsedAt: second))
        #expect(ExerciseUsage(pressCopy) == ExerciseUsage(sessions: 1, templates: 0, lastUsedAt: second))
        #expect(ExerciseUsage(unused) == ExerciseUsage())
        #expect(ExerciseUsage(unused).summary() == "Not used yet")
        #expect(ExerciseUsage(sessions: 0, templates: 2).summary() == "In 2 templates, not done yet")
        #expect(ExerciseUsage(bench).summary(now: start).hasPrefix("Used 2 times · last "))
    }

    @Test func searchFindsAMovementOrAVariant() throws {
        let exercises = [bench, incline, squat]
        #expect(exercises.filter(try #require(GymSearch("incline")).matches) == [incline])
        #expect(exercises.filter(try #require(GymSearch("bench")).matches) == [bench, incline])
    }

    // MARK: 9.2

    @Test func renamingShowsEverywhere() throws {
        try store.rename(bench, movement: " Flat Bench ", variant: " Barbell ")

        #expect(bench.displayName == "Flat Bench (Barbell)")
        #expect(TemplateDraft(template).groups[0].exercises[0].definition.displayName == "Flat Bench (Barbell)")
        let past = try store.finishedSessions().map { SessionDetail($0).groups[0].exercises[0].name }
        #expect(past == ["Flat Bench (Barbell)", "Flat Bench (Barbell)"])
    }

    @Test func aNameAnotherExerciseHasIsRefused() throws {
        #expect(try store.exercise(movement: "bench press", variant: "incline", other: bench) == incline)
        #expect(try store.exercise(movement: "Bench Press", variant: nil, other: bench) == nil)
        #expect(throws: GymStoreError.nameTaken) {
            try store.rename(bench, movement: "BENCH PRESS", variant: "Incline")
        }
        #expect(bench.displayName == "Bench Press")
    }

    // MARK: 9.3a

    @Test func namesCompareIgnoringCaseSpacesAndPunctuation() {
        #expect(ExerciseName.normalized("Chest Press") == "chestpress")
        #expect(ExerciseName.normalized("  chest   press ") == "chestpress")
        #expect(ExerciseName.normalized("Chest-press!") == "chestpress")
        #expect(ExerciseName.normalized("Préss") == "press")
        #expect(ExerciseName.normalized(nil) == "")
        #expect(ExerciseName.normalized("Pull-up") != ExerciseName.normalized("Push-up"))
    }

    @Test func possibleDuplicatesGroupMatchingNames() {
        let groups = ExerciseLibrary.possibleDuplicates(in: [bench, incline, pressCopy, squat, unused])
        #expect(groups.map { Set($0.map(\.listName)) } == [["Bench Press", "bench-press"]])
    }

    // MARK: 9.3b

    @Test func mergeMovesEveryReferenceAndKeepsTheSets() throws {
        let setsBefore = Set(try context.fetch(FetchDescriptor<SetEntry>()).map(\.uuid))
        #expect(ExerciseUsage(of: [pressCopy]).mergeImpactText == "Updates 0 templates and 1 session")

        try store.merge([bench, pressCopy], into: bench)

        let exercises = try context.fetch(FetchDescriptor<ExerciseDef>())
        #expect(!exercises.contains { $0.movement == "bench-press" })
        let references =
            try context.fetch(FetchDescriptor<SessionExercise>()).map(\.exerciseDef)
            + context.fetch(FetchDescriptor<TemplateExercise>()).map(\.exerciseDef)
        #expect(references.allSatisfy { reference in reference.map(exercises.contains) == true })
        #expect(Set(try context.fetch(FetchDescriptor<SetEntry>()).map(\.uuid)) == setsBefore)
        let heavy = try #require(try context.fetch(FetchDescriptor<SetEntry>()).first { $0.note == "Heavy" })
        #expect(heavy.exercise?.exerciseDef == bench)
        #expect(ExerciseUsage(bench).sessions == 2)
    }

    @Test func mergingIntoTheCopyKeepsItsName() throws {
        #expect(ExerciseUsage(of: [bench]).mergeImpactText == "Updates 1 template and 2 sessions")
        try store.merge([bench, pressCopy], into: pressCopy)
        #expect(TemplateDraft(template).groups[0].exercises[0].definition.movement == "bench-press")
        #expect(try store.exercise(movement: "Bench Press", variant: nil) == nil)
    }

    // MARK: 9.4

    @Test func onlyUnusedExercisesDelete() throws {
        try store.delete(unused)
        #expect(try store.exercise(movement: "Arnold Press", variant: nil) == nil)

        #expect(throws: GymStoreError.exerciseInUse) { try store.delete(pressCopy) }
        #expect(ExerciseUsage(pressCopy).inUseText == "Used in 1 session")
        #expect(ExerciseUsage(bench).inUseText == "Used in 2 sessions and 1 template")
        #expect(try store.exercise(movement: "bench-press", variant: nil) == pressCopy)
    }
}
