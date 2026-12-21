import Foundation

// MARK: - Reading a backup (8.3)

extension GymBackup {
    /// Reads a backup file, or says in plain words why it can't.
    static func decode(_ data: Data) throws(BackupError) -> GymBackup {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            if let date = try? Date(text, strategy: dateFormat) { return date }
            if let date = try? Date(text, strategy: .iso8601) { return date }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an ISO 8601 date: \(text)")
        }
        struct Header: Decodable { var schemaVersion: Int? }
        guard let header = try? decoder.decode(Header.self, from: data), let version = header.schemaVersion else {
            throw .notABackup
        }
        guard version <= currentSchemaVersion else { throw .newerVersion(version) }
        guard version >= 1 else { throw .notABackup }
        do {
            return try decoder.decode(GymBackup.self, from: data)
        } catch {
            throw .damaged
        }
    }

    /// How many of each record the file holds, for the preview before importing.
    var counts: String {
        [
            Self.count(exercises.count, "exercise"), Self.count(templates.count, "template"),
            Self.count(sessions.count, "workout"),
        ].joined(separator: ", ")
    }

    static func count(_ number: Int, _ noun: String) -> String {
        "\(number) \(number == 1 ? noun : noun + "s")"
    }
}

/// Why a file can't be imported, in words the user understands.
enum BackupError: Error, Equatable {
    case notABackup
    case newerVersion(Int)
    case damaged
    case unreadable

    var message: String {
        switch self {
        case .notABackup: "This file isn't a Habits backup."
        case .newerVersion: "This backup was made by a newer version of Habits. Update the app, then try again."
        case .damaged: "This backup is damaged or incomplete, so nothing was imported."
        case .unreadable: "The file couldn't be opened. Try again, or pick another file."
        }
    }
}
