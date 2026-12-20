import SwiftUI

/// The recap shown right after a workout is finished: how long it took, what was done against the
/// goals, and, if the plan changed on the way, what changed. Done closes it.
struct WorkoutSummarySheet: View {
    let session: Session

    @Environment(\.dismiss) private var dismiss

    /// Worked out once: what the workout changed compared with the template when it finished.
    @State private var changes: [PlanChange]?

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
                    if let changes, !changes.isEmpty { templateSection(changes) }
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
        .onAppear {
            if changes == nil { changes = session.planChanges }
        }
        .accessibilityIdentifier("gym-workout-summary")
    }

    private func templateSection(_ changes: [PlanChange]) -> some View {
        GroupedSection("Update template?") {
            ForEach(changes.indices, id: \.self) { index in
                ListRow(changes[index].text)
            }
        }
    }
}
