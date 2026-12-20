import Foundation

/// Where an export is written before it is shared: the app's Documents folder, which Files shows
/// as On My iPhone › Habits. A second export on the same day replaces the first.
enum BackupFile {
    static func write(_ backup: GymBackup, to folder: URL = .documentsDirectory) throws -> URL {
        let url = folder.appending(path: GymBackup.fileName(for: backup.exportedAt))
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try backup.encoded().write(to: url, options: .atomic)
        return url
    }
}
