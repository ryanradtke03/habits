import Foundation
import SwiftData
import Testing

@testable import Habits

struct DebugDataToolsTests {
    let context: ModelContext
    let store: GymStore

    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
    }

    @Test func deleteAllDataEmptiesEveryModel() throws {
        try store.insertSampleData()
        #expect(try !store.isEmpty())

        try store.deleteAllData()

        #expect(try store.isEmpty())
        #expect(try context.fetchCount(FetchDescriptor<TemplateGroup>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<TemplateExercise>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<SessionGroup>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<SessionExercise>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<SetEntry>()) == 0)
    }

    @Test func seedFlagDefaultsOff() {
        let key = "debug.seedSampleData"
        let saved = UserDefaults.standard.object(forKey: key)
        defer { UserDefaults.standard.set(saved, forKey: key) }

        UserDefaults.standard.removeObject(forKey: key)
        #expect(DebugFlags.seedSampleData == false)
    }
}
