import Foundation
import SwiftData
import Testing

@testable import Habits

/// Writing a backup into the store (8.3b): merge, replace, one transaction, and the summary.
@MainActor
struct ImportTests {
    private let now = Date(timeIntervalSince1970: 1_797_508_800)

    private func makeStore(sample: Bool) throws -> GymStore {
        let context = ModelContext(try AppModelContainer.inMemory())
        if sample { try SampleData.insert(into: context, now: now, sessionCount: 12) }
        let store = GymStore(context: context)
        try store.save()
        return store
    }

    /// A backup as it would be read from its file.
    private func roundTrip(_ store: GymStore) throws -> GymBackup {
        try GymBackup.decode(try store.backup(at: now).encoded())
    }

    private func count<Model: PersistentModel>(_: Model.Type, in store: GymStore) throws -> Int {
        try store.context.fetchCount(FetchDescriptor<Model>())
    }

    @Test(arguments: [ImportMode.merge, .replace])
    func exportThenImportIntoAnEmptyStoreReproducesIdenticalData(mode: ImportMode) throws {
        let original = try roundTrip(try makeStore(sample: true))
        let empty = try makeStore(sample: false)

        let summary = try empty.importBackup(original, mode: mode)

        #expect(try roundTrip(empty) == original)
        #expect(summary.sessions == original.sessions.count)
        #expect(summary.templates == original.templates.count)
        #expect(summary.exercises == original.exercises.count)
        #expect(summary.skipped == 0)
    }

    @Test func mergingTheSameBackupAgainSkipsEverything() throws {
        let store = try makeStore(sample: true)
        let backup = try roundTrip(store)
        let records = backup.exercises.count + backup.templates.count + backup.sessions.count

        let summary = try store.importBackup(backup, mode: .merge)

        #expect(summary == ImportSummary(mode: .merge, skipped: records))
        #expect(summary.message == "Nothing new to add. Skipped \(records) duplicates.")
        #expect(try roundTrip(store) == backup)
    }

    @Test func mergeAddsOnlyNewRecordsAndNumbersATakenTemplateTitle() throws {
        let phone = try makeStore(sample: false)
        try phone.createTemplate(from: legs(try phone.findOrCreateExercise(movement: "Squat", variant: nil)))
        let other = try makeStore(sample: false)
        try other.createTemplate(from: legs(try other.findOrCreateExercise(movement: "Squat", variant: nil)))
        var backup = try roundTrip(other)
        backup.exercises.append(try roundTrip(phone).exercises[0])

        let summary = try phone.importBackup(backup, mode: .merge)

        #expect(summary == ImportSummary(mode: .merge, exercises: 1, templates: 1, skipped: 1))
        #expect(try phone.templates().map(\.title).sorted() == ["LEGS", "LEGS 2"])
        #expect(try count(ExerciseDef.self, in: phone) == 2)
    }

    private func legs(_ squat: ExerciseDef) -> TemplateDraft {
        var draft = TemplateDraft(title: "LEGS")
        draft.groups = [.init(title: "MAIN", exercises: [.init(definition: squat, goal: .init(weight: 225))])]
        return draft
    }

    @Test func replaceDeletesWhatWasThereAndRestoresTheBackup() throws {
        let backup = try roundTrip(try makeStore(sample: true))
        let phone = try makeStore(sample: false)
        _ = try phone.findOrCreateExercise(movement: "Only on the phone", variant: nil)

        let summary = try phone.importBackup(backup, mode: .replace)

        #expect(try phone.exercise(movement: "Only on the phone", variant: nil) == nil)
        #expect(try roundTrip(phone) == backup)
        #expect(summary.message.hasPrefix("Restored \(backup.sessions.count) workouts"))
    }

    @Test(arguments: [ImportMode.merge, .replace])
    func anErrorPartWayLeavesTheDataUntouched(mode: ImportMode) throws {
        let phone = try makeStore(sample: true)
        let before = try roundTrip(phone)
        var damaged = try roundTrip(try makeStore(sample: true))
        damaged.sessions = damaged.sessions.map { session in
            var session = session
            session.id = UUID()
            return session
        }
        damaged.sessions[damaged.sessions.count - 1].groups[0].exercises[0].exerciseID = UUID()

        #expect(throws: BackupError.damaged) { try phone.importBackup(damaged, mode: mode) }
        #expect(try roundTrip(phone) == before)
    }

    @Test func onlyOneWorkoutStaysInProgressAfterAMerge() throws {
        let phone = try makeStore(sample: true)
        let phoneWorkout = try #require(try phone.inProgressSession())
        var backup = try roundTrip(try makeStore(sample: true))
        let index = try #require(backup.sessions.firstIndex { $0.status == .inProgress })
        backup.sessions[index].id = UUID()
        let lastSet = backup.sessions[index].groups.flatMap(\.exercises).flatMap(\.sets).map(\.loggedAt).max()

        try phone.importBackup(backup, mode: .merge)

        let unfinished = try phone.context.fetch(FetchDescriptor<Session>()).filter { $0.status == .inProgress }
        #expect(unfinished.map(\.uuid) == [phoneWorkout.uuid])
        let imported = try #require(try phone.session(id: backup.sessions[index].id))
        #expect(imported.status == .finished)
        #expect(imported.finishedAt == (lastSet ?? imported.createdAt))
    }

    @Test func summaryMessages() {
        #expect(
            ImportSummary(mode: .merge, exercises: 1, templates: 2, sessions: 12, skipped: 30).message
                == "Added 12 workouts, 2 templates and 1 exercise. Skipped 30 duplicates.")
        #expect(ImportSummary(mode: .merge, sessions: 1).message == "Added 1 workout, 0 templates and 0 exercises.")
        #expect(
            ImportSummary(mode: .replace, exercises: 5, templates: 1, sessions: 3).message
                == "Restored 3 workouts, 1 template and 5 exercises.")
    }
}
