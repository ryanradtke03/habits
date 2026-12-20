import Foundation
import SwiftData
import Testing

@testable import Habits

/// Checking a picked file before anything is written (8.3a).
@MainActor
struct ImportCheckTests {
    private func decode(_ json: String) -> Result<GymBackup, BackupError> {
        Result { () throws(BackupError) in try GymBackup.decode(Data(json.utf8)) }
    }

    @Test func aFileThatIsNotABackupIsRejected() {
        #expect(decode("not json") == .failure(.notABackup))
        #expect(decode(#"{"name": "something else"}"#) == .failure(.notABackup))
        #expect(decode(#"{"schemaVersion": 0}"#) == .failure(.notABackup))
    }

    @Test func aBackupFromANewerAppIsRejectedWithAPlainReason() {
        #expect(decode(#"{"schemaVersion": 2}"#) == .failure(.newerVersion(2)))
        #expect(BackupError.newerVersion(2).message.contains("newer version of Habits"))
    }

    @Test func aDamagedBackupIsRejected() {
        #expect(decode(#"{"schemaVersion": 1, "exercises": []}"#) == .failure(.damaged))
    }

    @Test func anExportReadsBackWithItsCounts() throws {
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))
        _ = try store.findOrCreateExercise(movement: "Squat", variant: nil)
        _ = try store.findOrCreateExercise(movement: "Dips", variant: nil)
        let exported = try store.backup(at: Date(timeIntervalSince1970: 1_797_508_800.125))

        let read = try GymBackup.decode(try exported.encoded())

        #expect(try read.encoded() == exported.encoded())
        #expect(read.counts == "2 exercises, 0 templates, 0 workouts")
    }

    @Test func plainISO8601DatesWithoutMillisecondsAlsoRead() throws {
        let json = """
            {"schemaVersion": 1, "exportedAt": "2026-12-20T10:00:00Z",
             "settings": {"weightStep": 5, "weekStart": "followPhone", "haptics": true},
             "exercises": [], "templates": [], "sessions": []}
            """
        let backup = try GymBackup.decode(Data(json.utf8))
        #expect(backup.exportedAt == Date(timeIntervalSince1970: 1_797_760_800))
    }
}
