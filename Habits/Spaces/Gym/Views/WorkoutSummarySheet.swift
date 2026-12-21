import SwiftUI

/// The recap shown right after a workout is finished: how long it took, what was done against the
/// goals, and, if the plan changed on the way, whether to update the template. Done closes it.
struct WorkoutSummarySheet: View {
    let session: Session

    /// The Finish button grows into this sheet (L8).
    static func zoomID(for session: Session) -> String { "finish-\(session.uuid.uuidString)" }

    @Environment(GymStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    /// Worked out once: what the workout changed compared with the template when it finished.
    @State private var changes: [PlanChange]?
    @State private var choice: TemplateChoice?
    @State private var updateFailed = false

    private enum TemplateChoice {
        case updated
        case kept
    }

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
        .alert("Couldn't update the template", isPresented: $updateFailed) {
        } message: {
            Text("The template and your workout are unchanged. Try again.")
        }
        .accessibilityIdentifier("gym-workout-summary")
    }

    @ViewBuilder
    private func templateSection(_ changes: [PlanChange]) -> some View {
        switch choice {
        case nil:
            VStack(alignment: .leading, spacing: Spacing.md) {
                GroupedSection(
                    "Update template?",
                    footer: "Your workout stays exactly as logged either way."
                ) {
                    ForEach(changes.indices, id: \.self) { index in
                        ListRow(changes[index].text)
                    }
                }
                // Stacked when they don't fit side by side.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.md) { templateButtons(fitting: true) }
                    VStack(alignment: .leading, spacing: Spacing.sm) { templateButtons(fitting: false) }
                }
                .padding(.horizontal, Spacing.lg)
            }
        case .updated?:
            GroupedSection { ListRow("Template updated", icon: "checkmark") }
        case .kept?:
            GroupedSection { ListRow("Template kept as it was", icon: "checkmark") }
        }
    }

    /// - Parameter fitting: Keep each on one line, so side by side is only chosen when both fit.
    @ViewBuilder
    private func templateButtons(fitting: Bool) -> some View {
        PillButton("Update template", systemImage: "arrow.triangle.2.circlepath", action: update)
            .fixedSize(horizontal: fitting, vertical: false)
        Button("Keep template") { choice = .kept }
            .font(Font.ds.subheadline)
            .foregroundStyle(Color.ds.primary)
            .fixedSize(horizontal: fitting, vertical: false)
            .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
    }

    private func update() {
        do {
            try store.updateTemplate(from: session)
            choice = .updated
        } catch {
            updateFailed = true
        }
    }
}
