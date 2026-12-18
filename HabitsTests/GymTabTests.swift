import Foundation
import Testing

@testable import Habits

@MainActor
struct GymTabTests {
    @Test func historyComesFirstAndIsTheInitialTab() {
        #expect(GymTab.allCases == [.history, .library])
        #expect(GymTab.initial == .history)
    }

    @Test func everyTabHasATitleAndIcon() {
        #expect(GymTab.allCases.map(\.title) == ["History", "Library"])
        #expect(GymTab.allCases.allSatisfy { !$0.icon.isEmpty })
    }

    /// Changing these would forget the tab users had selected.
    @Test func savedValuesAreStable() {
        #expect(GymTab.storageKey == "gym.selectedTab")
        #expect(GymTab(rawValue: "history") == .history)
        #expect(GymTab(rawValue: "library") == .library)
    }
}
