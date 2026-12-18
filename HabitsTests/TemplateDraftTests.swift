import Testing

@testable import Habits

@MainActor
struct TemplateDraftTests {
    @Test func aNewDraftIsEmpty() {
        #expect(TemplateDraft().isEmpty)
    }

    @Test func spacesAloneAreNothingToKeep() {
        #expect(TemplateDraft(title: "  \n").isEmpty)
    }

    @Test func aTypedTitleIsWorthKeeping() {
        #expect(!TemplateDraft(title: "CHEST and TRI").isEmpty)
    }
}
