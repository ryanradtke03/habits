import Foundation
import SwiftData
import Testing

@testable import Habits

/// The backup file (8.2a): its name, what it holds, UUIDs and UTC dates.
@MainActor
struct BackupTests {
    let context: ModelContext
    let store: GymStore
    /// Friday, December 11, 2026, 17:30 UTC.
    let start = Date(timeIntervalSince1970: 1_797_010_200)

    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
        let bench = ExerciseDef(movement: "Bench Press", variant: "Incline")
        let template = WorkoutTemplate(title: "PUSH", createdAt: start)
        context.insert(bench)
        context.insert(template)
        let group = TemplateGroup(title: "CHEST", note: "Slow", order: 0)
        template.groups = [group]
        group.exercises = [TemplateExercise(exerciseDef: bench, goalSets: 4, goalReps: 8, goalWeight: 185, order: 0)]
        try store.save()
        let session = try store.startSession(from: template, at: start)
        let exercise = try #require(session.groups.first?.exercises.first)
        try store.logSet(on: exercise, reps: 8, weight: 185, note: "Easy", at: start.addingTimeInterval(120.25))
        try store.setNote("Good day", on: session)
        try store.finish(session, at: start.addingTimeInterval(3600))
    }

    @Test func theFileIsNamedForTheDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        #expect(GymBackup.fileName(for: start, calendar: calendar) == "habits-backup-2026-12-11.json")
    }

    @Test func itHoldsEveryRecordWithItsUUID() throws {
        let settings = GymBackup.Settings(weightStep: 10, weekStart: .monday, haptics: false)
        let backup = try store.backup(settings: settings, at: start)
        let template = try #require(try store.templates().first)
        let session = try #require(try store.finishedSessions().first)

        #expect(backup.schemaVersion == GymBackup.currentSchemaVersion)
        #expect(backup.settings == settings)
        #expect(backup.exercises.map(\.movement) == ["Bench Press"])
        #expect(backup.exercises.first?.variant == "Incline")
        #expect(backup.templates.map(\.id) == [template.uuid])
        #expect(backup.templates.first?.groups.first?.exercises.first?.exerciseID == backup.exercises.first?.id)
        #expect(backup.sessions.map(\.id) == [session.uuid])
        #expect(backup.sessions.first?.templateID == template.uuid)
        #expect(backup.sessions.first?.note == "Good day")
        let set = try #require(backup.sessions.first?.groups.first?.exercises.first?.sets.first)
        #expect(set.reps == 8 && set.weight == 185 && set.note == "Easy")
        #expect(set.id == session.groups.first?.exercises.first?.sets.first?.uuid)
    }

    @Test func datesAreISO8601InUTC() throws {
        let json = try #require(String(bytes: try store.backup(at: start).encoded(), encoding: .utf8))
        #expect(json.contains("\"exportedAt\" : \"2026-12-11T17:30:00.000Z\""))
        #expect(json.contains("\"loggedAt\" : \"2026-12-11T17:32:00.250Z\""))
        #expect(json.contains("\"schemaVersion\" : 1"))
    }
}
