import Foundation
import Testing

@testable import Habits

@MainActor
struct SessionHistoryTests {
    /// Thursday, December 17, 2026, noon UTC.
    private let now = Date(timeIntervalSince1970: 1_797_508_800)

    private func calendar(firstWeekday: Int) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.timeZone = .gmt
        calendar.firstWeekday = firstWeekday
        return calendar
    }
    private var sundayWeeks: Calendar { calendar(firstWeekday: 1) }
    private var mondayWeeks: Calendar { calendar(firstWeekday: 2) }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0) throws -> Date {
        let parts = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return try #require(sundayWeeks.date(from: parts))
    }

    private func titles(_ dates: [Date], _ calendar: Calendar) -> [String] {
        SessionHistory.sections(
            for: dates.map { Session(title: "LEGS", createdAt: $0, status: .finished) },
            now: now,
            calendar: calendar
        ).map(\.title)
    }

    @Test func theFixedNowIsTheDayTheTestsAssume() throws {
        #expect(now == (try date(2026, 12, 17)))
        #expect(sundayWeeks.component(.weekday, from: now) == 5)
    }

    @Test func groupsByThisWeekLastWeekThenMonth() throws {
        let dates = try [
            date(2026, 12, 16), date(2026, 12, 14), date(2026, 12, 9), date(2026, 12, 2),
            date(2026, 11, 28), date(2026, 11, 3), date(2025, 12, 30),
        ]
        let sections = SessionHistory.sections(
            for: dates.map { Session(title: "LEGS", createdAt: $0, status: .finished) },
            now: now,
            calendar: sundayWeeks
        )

        #expect(
            sections.map(\.title) == ["This Week", "Last Week", "December", "November", "December 2025"])
        #expect(sections.map(\.sessions.count) == [2, 1, 1, 2, 1])
        #expect(sections.flatMap(\.sessions).map(\.createdAt) == dates)
        #expect(Set(sections.map(\.id)).count == sections.count)
    }

    @Test func sundayBelongsToTheWeekTheCalendarSays() throws {
        let sunday = try date(2026, 12, 13)
        #expect(titles([sunday], sundayWeeks) == ["This Week"])
        #expect(titles([sunday], mondayWeeks) == ["Last Week"])
    }

    @Test func aWorkoutCrossingMidnightStaysInTheWeekItStarted() throws {
        let lateSaturday = try date(2026, 12, 12, 23, 40)
        let firstMinute = try date(2026, 12, 13, 0, 0)
        #expect(titles([firstMinute, lateSaturday], sundayWeeks) == ["This Week", "Last Week"])
    }

    @Test func emptyHistoryHasNoSections() {
        #expect(titles([], sundayWeeks).isEmpty)
    }

    @Test func durationShowsHoursAndMinutes() {
        let session = Session(title: "LEGS", createdAt: now)
        #expect(SessionHistory.duration(of: session) == nil)

        session.finishedAt = now.addingTimeInterval(65 * 60)
        #expect(SessionHistory.duration(of: session) == "1h 5m")

        session.finishedAt = now.addingTimeInterval(45 * 60)
        #expect(SessionHistory.duration(of: session) == "45m")
    }
}
