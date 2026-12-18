import Foundation
import SwiftData
import Testing

@testable import Habits

@MainActor
struct SeedingTests {
    @Test func seedsAnEmptyStore() throws {
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))

        #expect(try store.seedSampleDataIfEmpty())
        #expect(try store.finishedSessions().count == SampleData.finishedSessionCount)
    }

    @Test func neverSeedsAStoreThatHasData() throws {
        let context = ModelContext(try AppModelContainer.inMemory())
        let store = GymStore(context: context)
        context.insert(WorkoutTemplate(title: "My real template"))
        try context.save()

        #expect(try store.seedSampleDataIfEmpty() == false)
        #expect(try context.fetch(FetchDescriptor<WorkoutTemplate>()).map(\.title) == ["My real template"])
    }

    @Test func seedingTwiceDoesNotDuplicate() throws {
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))
        try store.seedSampleDataIfEmpty()
        try store.seedSampleDataIfEmpty()

        #expect(try store.templates().count == 4)
    }

    @Test func previewContainerHoldsTheSampleData() throws {
        let container = try SampleDataPreview.makeContainer()
        let store = GymStore(context: container.mainContext)

        #expect(try store.templates().count == 4)
        #expect(try store.finishedSessions().count == SampleData.finishedSessionCount)
        #expect(try store.inProgressSession() != nil)
    }

    /// Runs against a real on-disk store, since that is what the Debug menu resets.
    @Test func resetWipesAndReseedsInUnderTwoSeconds() throws {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "reset-\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: url) }
        let schema = AppModelContainer.schema
        let container = try ModelContainer(
            for: schema,
            migrationPlan: GymMigrationPlan.self,
            configurations: ModelConfiguration(schema: schema, url: url)
        )
        let context = ModelContext(container)
        let store = GymStore(context: context)
        try store.insertSampleData()
        let realTemplate = WorkoutTemplate(title: "Will be wiped")
        context.insert(realTemplate)
        try context.save()

        let clock = ContinuousClock()
        let elapsed = try clock.measure {
            try store.resetData(reseed: true)
        }

        #expect(elapsed < .seconds(2), "Reset took \(elapsed)")
        #expect(try store.templates().count == 4)
        #expect(try store.templates().allSatisfy { $0.title != "Will be wiped" })
        #expect(try store.finishedSessions().count == SampleData.finishedSessionCount)
        #expect(try store.inProgressSession() != nil)
    }

    @Test func resetWithoutReseedLeavesStoreEmpty() throws {
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))
        try store.insertSampleData()

        try store.resetData(reseed: false)

        #expect(try store.isEmpty())
    }
}
