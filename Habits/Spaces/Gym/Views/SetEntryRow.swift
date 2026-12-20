import SwiftUI

/// The row that logs the next set of an exercise, filled in with the most likely values.
struct SetEntryRow: View {
    let prefill: SetPrefill
    let isBodyweight: Bool

    @State private var reps: Int
    @State private var weight: Double?

    init(prefill: SetPrefill, isBodyweight: Bool) {
        self.prefill = prefill
        self.isBodyweight = isBodyweight
        _reps = State(initialValue: prefill.reps)
        _weight = State(initialValue: prefill.weight)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(prefill.source.text)
                .font(Font.ds.footnote)
                .foregroundStyle(Color.ds.textSecondary)
            SetValueSteppers(name: "Next set", reps: $reps, weight: $weight, isBodyweight: isBodyweight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
    }
}

/// Steppers for a set's reps and weight, side by side when they fit. A bodyweight set shows "BW"
/// instead of a weight.
struct SetValueSteppers: View {
    static let repsRange = 1...999
    static let weightStep = 5.0
    /// The finest weight that can be typed.
    static let typedWeightStep = 0.25

    /// Which set, for VoiceOver, e.g. "Set 2".
    let name: String
    @Binding var reps: Int
    @Binding var weight: Double?
    let isBodyweight: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: Spacing.md) { steppers }
            VStack(alignment: .leading, spacing: Spacing.md) { steppers }
        }
    }

    @ViewBuilder private var steppers: some View {
        LabeledControl("Reps") {
            NumberEntryStepper("\(name) reps", value: $reps, range: Self.repsRange)
        }
        if isBodyweight {
            LabeledControl("Weight") {
                Text(WeightText.bodyweight)
                    .font(Font.ds.headline)
                    .foregroundStyle(Color.ds.textSecondary)
                    .frame(minHeight: Spacing.minTapTarget)
                    .accessibilityLabel("Bodyweight")
            }
        } else {
            LabeledControl("Weight (lb)") {
                NumberEntryStepper(
                    "\(name) weight in pounds", value: $weight, step: Self.weightStep,
                    typedStep: Self.typedWeightStep, range: TemplateDraft.Goal.weightRange)
            }
        }
    }
}

/// A control with a small label above it. The control has its own label for VoiceOver.
struct LabeledControl<Control: View>: View {
    private let label: String
    private let control: Control

    init(_ label: String, @ViewBuilder control: () -> Control) {
        self.label = label
        self.control = control()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(label)
                .font(Font.ds.caption)
                .foregroundStyle(Color.ds.textSecondary)
                .accessibilityHidden(true)
            control
        }
    }
}
