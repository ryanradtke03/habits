import Foundation

/// The short description of a template in a list: how big it is and when it was last used.
enum TemplateSummary {
    /// Two lines, e.g. "2 groups · 5 exercises" and "Last used yesterday".
    static func subtitle(
        for template: WorkoutTemplate,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> String {
        let groups = template.groups.count
        let exercises = template.groups.reduce(0) { $0 + $1.exercises.count }
        return """
            \(groups) \(groups == 1 ? "group" : "groups") · \(exercises) \(exercises == 1 ? "exercise" : "exercises")
            \(lastUsed(template.lastUsedAt, now: now, calendar: calendar))
            """
    }

    /// "Last used today", "Last used yesterday", "Last used Dec 9" or, in another year,
    /// "Last used Dec 9, 2025". "Not used yet" if no workout was started from it.
    static func lastUsed(_ date: Date?, now: Date = .now, calendar: Calendar = .current) -> String {
        guard let date else { return "Not used yet" }
        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)
        ).day
        if days == 0 { return "Last used today" }
        if days == 1 { return "Last used yesterday" }

        var style = Date.FormatStyle(calendar: calendar, timeZone: calendar.timeZone)
            .month(.abbreviated).day()
        if !calendar.isDate(date, equalTo: now, toGranularity: .year) {
            style = style.year()
        }
        return "Last used \(date.formatted(style))"
    }
}
