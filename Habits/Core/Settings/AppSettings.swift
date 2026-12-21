import Foundation

/// App-wide settings, kept in `UserDefaults` so they save at once. Views read them with
/// `@AppStorage(AppSettings.<key>)`, so a change applies everywhere without a restart.
enum AppSettings {
    static let weightStepKey = "settings.weightStep"
    static let weekStartKey = "settings.weekStart"
    static let hapticsKey = Haptic.settingKey
    /// Seconds since 1970 of the last finished export. 0 means never.
    static let lastBackupKey = "settings.lastBackup"

    /// How far − and + move a weight, in pounds.
    static let weightSteps: [Double] = [2.5, 5, 10]
    static let defaultWeightStep = 5.0

    static var weightStep: Double {
        let step = UserDefaults.standard.double(forKey: weightStepKey)
        return weightSteps.contains(step) ? step : defaultWeightStep
    }

    static var weekStart: WeekStart {
        UserDefaults.standard.string(forKey: weekStartKey).flatMap(WeekStart.init) ?? .followPhone
    }

    static var hapticsOn: Bool {
        UserDefaults.standard.object(forKey: hapticsKey) as? Bool ?? true
    }

    static var lastBackup: Date? {
        get { BackupReminder.date(fromStored: UserDefaults.standard.double(forKey: lastBackupKey)) }
        set { UserDefaults.standard.set(newValue?.timeIntervalSince1970 ?? 0, forKey: lastBackupKey) }
    }
}

/// Which day "This Week" starts on.
enum WeekStart: String, CaseIterable, Identifiable, Codable {
    case followPhone
    case sunday
    case monday

    var id: Self { self }

    /// The saved choice, or Follow phone.
    static var stored: WeekStart {
        UserDefaults.standard.string(forKey: AppSettings.weekStartKey).flatMap(WeekStart.init) ?? .followPhone
    }

    var title: String {
        switch self {
        case .followPhone: "Follow phone"
        case .sunday: "Sunday"
        case .monday: "Monday"
        }
    }

    /// `base` with its first weekday set to this one. Follow phone keeps `base`'s own.
    func calendar(_ base: Calendar = .current) -> Calendar {
        var calendar = base
        switch self {
        case .followPhone: break
        case .sunday: calendar.firstWeekday = 1
        case .monday: calendar.firstWeekday = 2
        }
        return calendar
    }
}

/// When Settings asks for a new backup.
enum BackupReminder {
    static let maxAge: TimeInterval = 14 * 86_400

    /// True when there has never been a backup, or the last one is over 14 days old.
    static func isDue(lastBackup: Date?, now: Date = .now) -> Bool {
        guard let lastBackup else { return true }
        return now.timeIntervalSince(lastBackup) > maxAge
    }

    static func date(fromStored seconds: Double) -> Date? {
        seconds > 0 ? Date(timeIntervalSince1970: seconds) : nil
    }
}
