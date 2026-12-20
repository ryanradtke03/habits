import SwiftUI

/// The recap shown right after a workout is finished: how long it took and what was done against
/// the goals. Done closes it.
struct WorkoutSummarySheet: View {
    let session: Session

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let summary = WorkoutSummary(SessionDetail(session))

        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    GroupedSection {
                        ListRow("Duration", value: summary.duration)
                        ListRow("Exercises completed", value: summary.exercisesText)
                        ListRow("Total sets", value: "\(summary.totalSets)")
                        ListRow("Total reps", value: "\(summary.totalReps)")
                    }
                    GroupedSection("Exercises") {
                        ForEach(summary.exercises) { exercise in
                            ListRow(
                                exercise.name,
                                subtitle: "\(exercise.totals.setsText) sets",
                                value: exercise.totals.topWeightText
                            )
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(exercise.name), \(exercise.totals.accessibilityLabel)")
                        }
                    }
                }
                .padding(Spacing.lg)
            }
            .scrollEdgeEffectStyle(.soft, for: .vertical)
            .background(Color.ds.bg)
            .navigationTitle(session.title)
            .navigationSubtitle("Workout finished")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .accessibilityIdentifier("gym-workout-summary")
    }
}
