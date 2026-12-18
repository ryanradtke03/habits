import SwiftUI
import Testing

@testable import Habits

@MainActor
struct ContentComponentsTests {
    @Test func rowLabelJoinsTitleSubtitleAndValue() {
        let label = ListRowSpec.accessibilityLabel(title: "Squat", subtitle: "5 × 5", value: "225 lb")
        #expect(label == "Squat, 5 × 5, 225 lb")
    }

    @Test func rowLabelSkipsMissingAndEmptyParts() {
        #expect(ListRowSpec.accessibilityLabel(title: "Units", subtitle: nil, value: "Pounds") == "Units, Pounds")
        #expect(ListRowSpec.accessibilityLabel(title: "Bench", subtitle: "", value: nil) == "Bench")
    }

    @Test func separatorStartsAtRowText() {
        #expect(ListRowSpec.separatorLeading(hasIcon: false, iconWidth: Spacing.rowIcon) == Spacing.xl)
        #expect(
            ListRowSpec.separatorLeading(hasIcon: true, iconWidth: Spacing.rowIcon)
                == Spacing.xl + Spacing.rowIcon + Spacing.md
        )
    }

    @Test func trailingClosureIsTheActionWithoutAnAccessory() {
        let row = ListRow("Units", value: "Pounds") {}
        #expect(type(of: row) == ListRow<EmptyView>.self)
    }

    @Test func viewBuilderClosureBecomesTheAccessory() {
        let row = ListRow("Rest timer") { Toggle("Rest timer", isOn: .constant(true)) }
        #expect(type(of: row) == ListRow<Toggle<Text>>.self)
    }

    @Test func emptyStateShowsActionOnlyWithTitleAndAction() {
        #expect(EmptyState("A", systemImage: "star", message: "B", actionTitle: "Go") {}.showsAction)
        #expect(!EmptyState("A", systemImage: "star", message: "B", actionTitle: "Go").showsAction)
        #expect(!EmptyState("A", systemImage: "star", message: "B") {}.showsAction)
    }
}
