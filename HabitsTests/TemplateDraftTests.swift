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

    // MARK: - Title rules

    @Test func theTitleIsTrimmedButOtherwiseKeptAsTyped() {
        #expect(TemplateDraft(title: "  CHEST and TRI \n").trimmedTitle == "CHEST and TRI")
    }

    @Test(arguments: ["", "   "])
    func aTitleIsRequired(title: String) {
        #expect(TemplateDraft(title: title).titleProblem(existingTitles: []) == .missing)
    }

    @Test func aTitleHasOneToFortyCharacters() {
        func problem(length: Int) -> TemplateDraft.TitleProblem? {
            TemplateDraft(title: String(repeating: "a", count: length)).titleProblem(existingTitles: [])
        }
        #expect(problem(length: 1) == nil)
        #expect(problem(length: 40) == nil)
        #expect(problem(length: 41) == .tooLong)
    }

    @Test func spacesAroundTheTitleDoNotCountTowardsItsLength() {
        let title = "  " + String(repeating: "a", count: 40) + "  "
        #expect(TemplateDraft(title: title).titleProblem(existingTitles: []) == nil)
    }

    @Test(arguments: ["LEGS", "legs", " Legs "])
    func aTitleInUseIsADuplicateInAnyCase(title: String) {
        #expect(TemplateDraft(title: title).titleProblem(existingTitles: ["CHEST", "LEGS"]) == .duplicate)
    }

    @Test func aTitleThatOnlyContainsAnotherIsFine() {
        #expect(TemplateDraft(title: "LEGS 2").titleProblem(existingTitles: ["LEGS"]) == nil)
    }
}
