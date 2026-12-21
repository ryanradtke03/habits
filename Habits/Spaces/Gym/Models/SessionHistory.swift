import Foundation

/// One heading on the History list and the workouts under it.
struct HistorySection: Identifiable {
    let title: String
    /// The first moment of the week or month the section covers.
    let start: Date
    var sessions: [Session]

    /// Titles alone are unique: months outside this year include the year.
    var id: String { title }
}

/// Groups past workouts for the History list: This Week, Last Week, then by month.
enum SessionHistory {
    /// Sections in the order of `sessions`, which must be sorted newest first.
    ///
    /// A workout belongs to the day it started. Weeks start on the calendar's first weekday,
    /// which follows the phone's setting.
    static func sections(
        for sessions: [Session],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [HistorySection] {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let lastWeek = calendar.date(byAdding: .weekOfYear, value: -1, to: thisWeek) ?? thisWeek

        var sections: [HistorySection] = []
        for session in sessions {
            let start: Date
            let title: String
            if session.createdAt >= thisWeek {
                (start, title) = (thisWeek, "This Week")
            } else if session.createdAt >= lastWeek {
                (start, title) = (lastWeek, "Last Week")
            } else {
                start = calendar.dateInterval(of: .month, for: session.createdAt)?.start ?? session.createdAt
                title = monthTitle(for: start, now: now, calendar: calendar)
            }

            if sections.last?.title == title {
                sections[sections.count - 1].sessions.append(session)
            } else {
                sections.append(HistorySection(title: title, start: start, sessions: [session]))
            }
        }
        return sections
    }

    /// "November", or "November 2025" when it isn't this year.
    private static func monthTitle(for month: Date, now: Date, calendar: Calendar) -> String {
        var style = Date.FormatStyle(calendar: calendar, timeZone: calendar.timeZone).month(.wide)
        if !calendar.isDate(month, equalTo: now, toGranularity: .year) {
            style = style.year()
        }
        return month.formatted(style)
    }

    /// How long a workout took, e.g. "1h 5m". Nil until it is finished.
    static func duration(of session: Session) -> String? {
        session.finishedAt.map { duration(from: session.createdAt, to: $0) }
    }

    /// When a workout ran: "5:30 PM – 6:40 PM", or with both dates when it went past midnight:
    /// "Dec 11, 11:40 PM – Dec 12, 12:52 AM". Just the start time until it is finished.
    static func timeRange(
        from start: Date, to end: Date?, calendar: Calendar = .current, locale: Locale = .current
    ) -> String {
        let time = Date.FormatStyle(
            date: .omitted, time: .shortened, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        guard let end else { return start.formatted(time) }
        guard !calendar.isDate(start, inSameDayAs: end) else {
            return "\(start.formatted(time)) – \(end.formatted(time))"
        }
        let day = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .month(.abbreviated).day()
        return "\(start.formatted(day)), \(start.formatted(time)) – \(end.formatted(day)), \(end.formatted(time))"
    }

    /// The time between two moments, e.g. "1h 5m". Never negative.
    static func duration(from start: Date, to end: Date) -> String {
        let seconds = max(0, end.timeIntervalSince(start))
        return Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }
}
