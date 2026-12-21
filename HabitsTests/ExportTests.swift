import Foundation
import SwiftData
import Testing

@testable import Habits

/// Exporting (8.2b): the file written for the share sheet, and the 14-day reminder.
@MainActor
struct ExportTests {
    private let now = Date(timeIntervalSince1970: 1_797_508_800)

    @Test func theReminderShowsWithNoBackupOrOneOver14DaysOld() {
        #expect(BackupReminder.isDue(lastBackup: nil, now: now))
        #expect(!BackupReminder.isDue(lastBackup: now.addingTimeInterval(-86_400), now: now))
        #expect(!BackupReminder.isDue(lastBackup: now.addingTimeInterval(-14 * 86_400), now: now))
        #expect(BackupReminder.isDue(lastBackup: now.addingTimeInterval(-14 * 86_400 - 60), now: now))
    }

    @Test func zeroStoredMeansNeverBackedUp() {
        #expect(BackupReminder.date(fromStored: 0) == nil)
        #expect(BackupReminder.date(fromStored: now.timeIntervalSince1970) == now)
    }

    @Test func exportWritesOneFileNamedForTheDayAndReplacesThatDaysFile() throws {
        let folder = URL.temporaryDirectory.appending(path: "export-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))
        _ = try store.findOrCreateExercise(movement: "Squat", variant: nil)

        let first = try BackupFile.write(try store.backup(at: now), to: folder)
        _ = try store.findOrCreateExercise(movement: "Deadlift", variant: nil)
        let second = try BackupFile.write(try store.backup(at: now.addingTimeInterval(60)), to: folder)

        #expect(first == second)
        #expect(first.lastPathComponent == GymBackup.fileName(for: now))
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path()).count == 1)
        let text = try #require(String(bytes: try Data(contentsOf: second), encoding: .utf8))
        #expect(text.contains("Deadlift"))
    }
}
