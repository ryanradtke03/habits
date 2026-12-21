import Foundation

/// Everything the app holds, as one JSON file: `habits-backup-YYYY-MM-DD.json`.
///
/// Every record keeps its UUID, so an import can tell which records the phone already has. Dates
/// are ISO 8601 in UTC, with milliseconds.
struct GymBackup: Codable, Equatable {
    /// The version of this format. A file with a higher one comes from a newer app.
    static let currentSchemaVersion = 1

    var schemaVersion = Self.currentSchemaVersion
    var exportedAt: Date
    var settings: Settings
    var exercises: [Exercise]
    var templates: [Template]
    var sessions: [Session]

    struct Settings: Codable, Equatable {
        var weightStep: Double
        var weekStart: WeekStart
        var haptics: Bool

        /// What the app is set to now.
        static var current: Settings {
            Settings(
                weightStep: AppSettings.weightStep, weekStart: AppSettings.weekStart, haptics: AppSettings.hapticsOn)
        }

        /// Makes these the app's settings.
        func apply(to defaults: UserDefaults = .standard) {
            defaults.set(weightStep, forKey: AppSettings.weightStepKey)
            defaults.set(weekStart.rawValue, forKey: AppSettings.weekStartKey)
            defaults.set(haptics, forKey: AppSettings.hapticsKey)
        }
    }

    struct Exercise: Codable, Equatable {
        var id: UUID
        var movement: String
        var variant: String?
        var createdAt: Date
    }

    struct Template: Codable, Equatable {
        var id: UUID
        var title: String
        var createdAt: Date
        var lastUsedAt: Date?
        var groups: [TemplateGroup]
    }

    struct TemplateGroup: Codable, Equatable {
        var id: UUID
        var title: String
        var note: String
        var order: Int
        var exercises: [TemplateExercise]
    }

    struct TemplateExercise: Codable, Equatable {
        var id: UUID
        var exerciseID: UUID?
        var goalSets: Int
        var goalReps: Int
        var goalWeight: Double?
        var isBodyweight: Bool
        var order: Int
        /// Its "Pick N" slot. Missing in backups made before slots existed.
        var choiceID: UUID?
        var choicePick: Int?
    }

    struct Session: Codable, Equatable {
        var id: UUID
        var title: String
        var createdAt: Date
        var finishedAt: Date?
        var status: SessionStatus
        var note: String
        var templateID: UUID?
        var groups: [SessionGroup]
    }

    struct SessionGroup: Codable, Equatable {
        var id: UUID
        var title: String
        var note: String
        var order: Int
        var exercises: [SessionExercise]
    }

    struct SessionExercise: Codable, Equatable {
        var id: UUID
        var exerciseID: UUID?
        var goalSets: Int
        var goalReps: Int
        var goalWeight: Double?
        var isBodyweight: Bool
        var note: String
        var order: Int
        var sets: [SetEntry]
        /// Its "Pick N" slot. Missing in backups made before slots existed.
        var choiceID: UUID?
        var choicePick: Int?
    }

    struct SetEntry: Codable, Equatable {
        var id: UUID
        var reps: Int
        var weight: Double?
        var isBodyweight: Bool
        var loggedAt: Date
        var note: String
    }
}

// MARK: - File

extension GymBackup {
    /// "habits-backup-2026-12-20.json", for the day in the phone's time zone.
    static func fileName(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let day = String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
        return "habits-backup-\(day).json"
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(Self.dateText(date))
        }
        return try encoder.encode(self)
    }

    static let dateFormat = Date.ISO8601FormatStyle(includingFractionalSeconds: true, timeZone: .gmt)
    private static let secondsFormat = Date.ISO8601FormatStyle(timeZone: .gmt)

    /// "2026-12-11T17:32:00.250Z": UTC, rounded to the millisecond. Rounded here rather than by the
    /// formatter, which cuts off, so a date read back from the file writes the same text again.
    static func dateText(_ date: Date) -> String {
        let milliseconds = Int64((date.timeIntervalSince1970 * 1000).rounded())
        let (seconds, fraction) = milliseconds.quotientAndRemainder(dividingBy: 1000)
        let whole = Date(timeIntervalSince1970: TimeInterval(seconds) + (fraction < 0 ? -1 : 0))
        let text = whole.formatted(Self.secondsFormat)
        return text.dropLast() + String(format: ".%03lldZ", (fraction + 1000) % 1000)
    }
}
