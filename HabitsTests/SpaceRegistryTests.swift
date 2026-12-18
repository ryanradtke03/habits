import Testing

@testable import Habits

@MainActor
struct SpaceRegistryTests {
    let registry = SpaceRegistry.standard

    @Test func listsGymFoodAndDailyInOrder() {
        #expect(registry.spaces.map(\.id) == [.gym, .food, .daily])
        #expect(registry.spaces.map(\.name) == ["Gym", "Food", "Daily"])
    }

    @Test func onlyGymIsAvailable() {
        #expect(registry.space(.gym)?.isAvailable == true)
        #expect(registry.space(.food)?.isAvailable == false)
        #expect(registry.space(.daily)?.isAvailable == false)
    }

    @Test func everySpaceHasAnIconAndUniqueID() {
        #expect(registry.spaces.allSatisfy { !$0.icon.isEmpty })
        #expect(Set(registry.spaces.map(\.id)).count == registry.spaces.count)
    }

    @Test func gymUsesTheGymTheme() {
        #expect(registry.space(.gym)?.theme == .gym)
    }
}
