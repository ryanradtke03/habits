import SwiftUI

/// The row that logs the next set of an exercise, filled in with the most likely values: when they
/// are right, logging takes one tap.
struct SetEntryRow: View {
    /// The number the set will get.
    let number: Int
    let prefill: SetPrefill
    let isBodyweight: Bool
    /// Logs a set with these reps, weight and note.
    let onLog: (Int, Double?, String) -> Void

    @State private var reps: Int
    @State private var weight: Double?
    @State private var note = ""
    @State private var isAddingNote = false

    init(number: Int, prefill: SetPrefill, isBodyweight: Bool, onLog: @escaping (Int, Double?, String) -> Void) {
        self.number = number
        self.prefill = prefill
        self.isBodyweight = isBodyweight
        self.onLog = onLog
        _reps = State(initialValue: prefill.reps)
        _weight = State(initialValue: prefill.weight)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(prefill.source.text)
                .font(Font.ds.footnote)
                .foregroundStyle(Color.ds.textSecondary)
            SetValueSteppers(name: "Next set", reps: $reps, weight: $weight, isBodyweight: isBodyweight)
            HStack(spacing: Spacing.md) {
                PillButton("Log set \(number)", systemImage: "checkmark") { onLog(reps, weight, note) }
                if !isAddingNote {
                    Button("Add note") { isAddingNote = true }
                        .font(Font.ds.subheadline)
                        .foregroundStyle(Color.ds.primary)
                        .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                        .accessibilityLabel("Add a note to set \(number)")
                }
            }
            // Under the button, so the keyboard never covers the button while the note is typed.
            if isAddingNote {
                LineNoteField("Note for set \(number)", text: $note, startsFocused: true) {
                    if note.trimmed.isEmpty { isAddingNote = false }
                }
            }
        }
        .onChange(of: prefill) {
            // A set was logged or deleted.
            reps = prefill.reps
            weight = prefill.weight
            note = ""
            isAddingNote = false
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
    /// The finest weight that can be typed.
    static let typedWeightStep = 0.25

    /// Which set, for VoiceOver, e.g. "Set 2".
    let name: String
    @Binding var reps: Int
    @Binding var weight: Double?
    let isBodyweight: Bool

    /// How far − and + move the weight, from Settings.
    @AppStorage(AppSettings.weightStepKey) private var weightStep = AppSettings.defaultWeightStep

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
                    "\(name) weight in pounds", value: $weight, step: weightStep,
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
