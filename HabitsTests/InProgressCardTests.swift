import Foundation
import Testing

@testable import Habits

@MainActor
struct InProgressCardTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
    private let start = Date(timeIntervalSince1970: 1_797_528_600)

    private func detail(sets: Int, hoursLater: Double) -> String {
        InProgressCardSpec.detail(
            startedAt: start,
            setsLogged: sets,
            now: start.addingTimeInterval(hoursLater * 3600),
            calendar: calendar
        )
    }

    @Test func setCountIsPluralizedCorrectly() {
        #expect(detail(sets: 0, hoursLater: 1).hasSuffix("· 0 sets"))
        #expect(detail(sets: 1, hoursLater: 1).hasSuffix("· 1 set"))
        #expect(detail(sets: 2, hoursLater: 1).hasSuffix("· 2 sets"))
    }

    @Test func aWorkoutFromAnEarlierDayShowsItsDate() {
        #expect(!detail(sets: 1, hoursLater: 0).contains("2026"))
        #expect(detail(sets: 1, hoursLater: 48).contains("2026"))
    }
}
