import Foundation
import SwiftData
import Testing

@testable import Habits

struct AppModelContainerTests {
    @Test func inMemoryContainersStartEmptyAndAreIsolated() throws {
        let first = ModelContext(try AppModelContainer.inMemory())
        first.insert(ExerciseDef(movement: "Squat"))
        try first.save()

        let second = ModelContext(try AppModelContainer.inMemory())
        #expect(try first.fetchCount(FetchDescriptor<ExerciseDef>()) == 1)
        #expect(try second.fetchCount(FetchDescriptor<ExerciseDef>()) == 0)
    }

    @Test func schemaContainsAllGymModels() {
        #expect(AppModelContainer.schema.entities.count == 8)
    }
}
