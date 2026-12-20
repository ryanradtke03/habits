import SwiftUI

/// One exercise while working out: its name, goal, note and how many sets are done. Tapping it
/// expands it to show its totals, every logged set, and the row that logs the next one.
struct LogExerciseCard: View {
    let exercise: SessionDetail.Exercise
    /// What to fill in for the next set. Nil while the exercise is collapsed.
    let prefill: SetPrefill?
    /// Expands or collapses it. "Add Set" on a collapsed exercise does the same.
    let onToggle: () -> Void
    /// Logs the next set with these reps and weight.
    let onLog: (Int, Double?) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isExpanded: Bool { prefill != nil }

    var body: some View {
        GroupedSection {
            header
            if let prefill {
                ExerciseTotalsRow(totals: ExerciseTotals(exercise))
                ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                    LoggedSetRow(number: index + 1, set: set)
                }
                SetEntryRow(
                    number: exercise.sets.count + 1, prefill: prefill, isBodyweight: exercise.isBodyweight, onLog: onLog
                )
            }
        }
    }

    private var header: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: 0))

        return layout {
            Button(action: onToggle) {
                HStack(spacing: Spacing.md) {
                    summary
                    if isExpanded {
                        Image(systemName: "chevron.up")
                            .font(Font.ds.footnote)
                            .foregroundStyle(Color.ds.textSecondary)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, Spacing.xl)
                .padding(.vertical, Spacing.md)
                .contentShape(.rect)
            }
            .buttonStyle(DSPressButtonStyle())
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            if !isExpanded {
                PillButton("Add Set", systemImage: "plus", action: onToggle)
                    .accessibilityLabel("Add set to \(exercise.name)")
                    .padding(dynamicTypeSize.isAccessibilitySize ? [.horizontal, .bottom] : .trailing, Spacing.lg)
            }
        }
    }

    private var summary: some View {
        let totals = ExerciseTotals(exercise)

        return VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(exercise.name)
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.text)
            Text(exercise.goalText)
                .font(Font.ds.subheadline.monospacedDigit())
                .foregroundStyle(Color.ds.textSecondary)
            // The totals below say it when expanded.
            if !isExpanded {
                Text(totals.progressText)
                    .font(Font.ds.subheadline.monospacedDigit())
                    .foregroundStyle(
                        totals.isGoalMet ? AnyShapeStyle(Color.ds.primary) : AnyShapeStyle(Color.ds.textSecondary))
            }
            if !exercise.note.isEmpty {
                Text(exercise.note)
                    .font(Font.ds.subheadline)
                    .foregroundStyle(Color.ds.text)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
