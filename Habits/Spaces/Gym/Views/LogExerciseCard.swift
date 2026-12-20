import SwiftUI

/// One exercise while working out: its name, goal, note and how many sets are done.
struct LogExerciseCard: View {
    let exercise: SessionDetail.Exercise

    var body: some View {
        GroupedSection {
            summary
                .padding(.horizontal, Spacing.xl)
                .padding(.vertical, Spacing.md)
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
            Text(totals.progressText)
                .font(Font.ds.subheadline.monospacedDigit())
                .foregroundStyle(
                    totals.isGoalMet ? AnyShapeStyle(Color.ds.primary) : AnyShapeStyle(Color.ds.textSecondary))
            if !exercise.note.isEmpty {
                Text(exercise.note)
                    .font(Font.ds.subheadline)
                    .foregroundStyle(Color.ds.text)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
