import SwiftUI

/// "PICK 1 OF 3", above the options of a "Pick N" slot while working out.
struct ChoiceSlotLabel: View {
    let pick: Int
    let count: Int

    var body: some View {
        Label("Pick \(pick) of \(count)", systemImage: "arrow.triangle.branch")
            .font(Font.ds.footnote)
            .textCase(.uppercase)
            .foregroundStyle(Color.ds.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.xl)
            .padding(.top, Spacing.xs)
            .accessibilityLabel("Pick \(pick) of the next \(count) exercises")
    }
}
