import Foundation
import SwiftData
import Testing

@testable import Habits

struct SampleDataTests {
    let context: ModelContext
    let store: GymStore
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
        try SampleData.insert(into: context, now: now)
    }

    @Test func hasTheFourTemplates() throws {
        let titles = Set(try context.fetch(FetchDescriptor<WorkoutTemplate>()).map(\.title))
        #expect(titles == ["CHEST and TRI", "BACK and BI", "LEGS", "SHOULDERS"])
    }

    @Test func hasThirtyFinishedSessionsOverEightWeeks() throws {
        let finished = try store.finishedSessions()
        #expect(finished.count == 30)

        let eightWeeksAgo = now.addingTimeInterval(-8 * 7 * 86_400)
        #expect(finished.allSatisfy { $0.createdAt >= eightWeeksAgo && $0.createdAt < now })
        #expect(finished.allSatisfy { ($0.finishedAt ?? .distantPast) > $0.createdAt })
        #expect(finished.allSatisfy { session in session.groups.flatMap(\.exercises).allSatisfy { !$0.sets.isEmpty } })

        // Spread across the range, not bunched up.
        let oldest = try #require(finished.last?.createdAt)
        #expect(oldest < now.addingTimeInterval(-7 * 7 * 86_400))
    }

    @Test func hasOneInProgressSessionWithTwoSets() throws {
        let sessions = try context.fetch(FetchDescriptor<Session>())
        #expect(sessions.filter { $0.status == .inProgress }.count == 1)

        let current = try #require(try store.inProgressSession())
        #expect(current.finishedAt == nil)
        #expect(current.groups.flatMap(\.exercises).flatMap(\.sets).count == 2)
        #expect(current.orderedGroups.first?.orderedExercises.first?.sets.count == 2)
    }

    @Test func exerciseDefsAreSharedAcrossTemplatesAndSessions() throws {
        let squat = try #require(
            try context.fetch(FetchDescriptor<ExerciseDef>()).first { $0.movement == "Squat" }
        )
        #expect(squat.templateExercises.count == 1)
        #expect(squat.sessionExercises.count > 5)
    }

    @Test func weightsTrendUpward() throws {
        let squats = try store.finishedSessions()
            .flatMap(\.orderedGroups).flatMap(\.orderedExercises)
            .filter { $0.exerciseDef?.movement == "Squat" }
            .sorted { ($0.sets.first?.loggedAt ?? .distantPast) < ($1.sets.first?.loggedAt ?? .distantPast) }
        let first = try #require(squats.first?.sets.first?.weight)
        let last = try #require(squats.last?.sets.first?.weight)
        #expect(last > first)
    }

    @Test func isDeterministic() throws {
        let other = ModelContext(try AppModelContainer.inMemory())
        try SampleData.insert(into: other, now: now)

        func fingerprint(_ context: ModelContext) throws -> [String] {
            try context.fetch(FetchDescriptor<SetEntry>(sortBy: [SortDescriptor(\.loggedAt)]))
                .map { "\($0.loggedAt.timeIntervalSince1970)-\($0.reps)-\($0.weight ?? -1)" }
        }
        #expect(try fingerprint(context) == fingerprint(other))
    }
}
