import SwiftUI

/// The row that logs the next set of an exercise, filled in with the most likely values.
struct SetEntryRow: View {
    let prefill: SetPrefill
    let isBodyweight: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(prefill.source.text)
                .font(Font.ds.footnote)
                .foregroundStyle(Color.ds.textSecondary)
            Text(valuesText)
                .font(Font.ds.headline.monospacedDigit())
                .foregroundStyle(Color.ds.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
    }

    private var valuesText: String {
        let load = isBodyweight ? WeightText.bodyweight : prefill.weight.map { WeightText.pounds($0) }
        return (["\(prefill.reps)"] + [load].compactMap { $0 }).joined(separator: " × ")
    }
}
