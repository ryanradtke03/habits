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

    /// The most recently changed backup in `folder`, if there is one.
    static func newest(in folder: URL = .documentsDirectory) -> URL? {
        let manager = FileManager.default
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        let files = (try? manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: keys)) ?? []
        let backups = files.filter { $0.lastPathComponent.hasPrefix("habits-backup-") && $0.pathExtension == "json" }
        return backups.max { modified($0) < modified($1) }
    }

    private static func modified(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }
}
