import SwiftUI

/// The sheet that sets an exercise's goal: sets × reps @ weight, or bodyweight.
struct GoalEditorSheet: View {
    let exerciseName: String
    let onSave: (TemplateDraft.Goal) -> Void

    private let original: TemplateDraft.Goal
    @State private var goal: TemplateDraft.Goal

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// How far − and + move the weight, from Settings.
    @AppStorage(AppSettings.weightStepKey) private var weightStep = AppSettings.defaultWeightStep

    init(exerciseName: String, goal: TemplateDraft.Goal, onSave: @escaping (TemplateDraft.Goal) -> Void) {
        self.exerciseName = exerciseName
        self.original = goal
        self.onSave = onSave
        _goal = State(initialValue: goal)
    }

    var body: some View {
        SheetScaffold("Goal", hasChanges: goal != original) {
            ScrollView {
                GroupedSection(exerciseName) {
                    row("Sets") {
                        NumberEntryStepper("Sets", value: $goal.sets, range: TemplateDraft.Goal.setsRange)
                    }
                    row("Reps") {
                        NumberEntryStepper("Reps", value: $goal.reps, range: TemplateDraft.Goal.repsRange)
                    }
                    row("Weight (lb)") {
                        if goal.isBodyweight {
                            Text(WeightText.bodyweight)
                                .font(Font.ds.headline)
                                .foregroundStyle(Color.ds.textSecondary)
                                .frame(minHeight: Spacing.minTapTarget)
                                .accessibilityLabel("Bodyweight")
                        } else {
                            NumberEntryStepper(
                                "Weight in pounds",
                                value: $goal.weight,
                                step: weightStep,
                                typedStep: TemplateDraft.Goal.weightStep,
                                range: TemplateDraft.Goal.weightRange
                            )
                        }
                    }
                    Toggle("Bodyweight (BW)", isOn: $goal.isBodyweight)
                        .font(Font.ds.body)
                        .foregroundStyle(Color.ds.text)
                        .tint(Color.ds.primary)
                        .padding(.horizontal, Spacing.xl)
                        .padding(.vertical, Spacing.sm)
                        .frame(minHeight: Spacing.minTapTarget)
                }
                .padding(Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { onSave(goal) }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ title: String, @ViewBuilder control: () -> some View) -> some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.sm))
            : AnyLayout(HStackLayout(spacing: Spacing.md))

        return layout {
            Text(title)
                .font(Font.ds.body)
                .foregroundStyle(Color.ds.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            control()
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.sm)
    }
}

#Preview {
    GoalEditorSheet(exerciseName: "Bench Press – Incline", goal: TemplateDraft.Goal()) { _ in }
        .spaceTheme(.gym)
        .preferredColorScheme(.dark)
}
