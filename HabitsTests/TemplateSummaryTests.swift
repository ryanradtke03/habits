import Foundation
import SwiftData
import Testing

@testable import Habits

@MainActor
struct TemplateSummaryTests {
    /// Thursday, December 17, 2026, noon UTC.
    private let now = Date(timeIntervalSince1970: 1_797_508_800)
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.timeZone = .gmt
        return calendar
    }

    private func lastUsed(daysAgo days: Double) -> String {
        TemplateSummary.lastUsed(now.addingTimeInterval(-days * 86_400), now: now, calendar: calendar)
    }

    @Test func lastUsedSaysTodayYesterdayOrTheDate() {
        #expect(TemplateSummary.lastUsed(nil, now: now, calendar: calendar) == "Not used yet")
        #expect(lastUsed(daysAgo: 0) == "Last used today")
        #expect(lastUsed(daysAgo: 0.4) == "Last used today")
        #expect(lastUsed(daysAgo: 0.6) == "Last used yesterday")
        #expect(lastUsed(daysAgo: 8) == "Last used Dec 9")
        #expect(lastUsed(daysAgo: 373) == "Last used Dec 9, 2025")
    }

    @Test func subtitleCountsGroupsAndExercises() throws {
        let context = ModelContext(try AppModelContainer.inMemory())
        let template = WorkoutTemplate(title: "LEGS")
        context.insert(template)
        func subtitle() -> String { TemplateSummary.subtitle(for: template, now: now, calendar: calendar) }
        #expect(subtitle() == "0 groups · 0 exercises\nNot used yet")

        let main = TemplateGroup(title: "Main", order: 0)
        template.groups.append(main)
        main.exercises.append(TemplateExercise(exerciseDef: nil, goalSets: 5, goalReps: 5, order: 0))
        #expect(subtitle() == "1 group · 1 exercise\nNot used yet")

        let accessories = TemplateGroup(title: "Accessories", order: 1)
        template.groups.append(accessories)
        for order in 0..<2 {
            accessories.exercises.append(
                TemplateExercise(exerciseDef: nil, goalSets: 3, goalReps: 12, order: order))
        }
        #expect(subtitle() == "2 groups · 3 exercises\nNot used yet")
    }
}
