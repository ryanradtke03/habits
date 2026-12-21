import SwiftData
import SwiftUI

/// One exercise in a session: its name, goal, note and totals, then every logged set. In edit
/// mode the notes and sets can be changed and sets deleted.
struct ExerciseCard: View {
    @Binding var exercise: SessionDetail.Exercise
    let isEditing: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GroupedSection {
            header
            ExerciseTotalsRow(totals: ExerciseTotals(exercise))
            if exercise.sets.isEmpty {
                ListRow("No sets logged")
            }
            ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                if isEditing {
                    SetEditRow(number: index + 1, set: binding(for: set)) { delete(set.id) }
                } else {
                    LoggedSetRow(number: index + 1, set: set)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(exercise.name)
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.text)
                .accessibilityAddTraits(.isHeader)
            Text(exercise.goalText)
                .font(Font.ds.subheadline.monospacedDigit())
                .foregroundStyle(Color.ds.textSecondary)
            if isEditing {
                NoteField("Note for \(exercise.name)", text: $exercise.note)
                    .padding(.top, Spacing.xs)
            } else if !exercise.note.isEmpty {
                Text(exercise.note)
                    .font(Font.ds.subheadline)
                    .foregroundStyle(Color.ds.text)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
    }

    /// Finds the set by ID, not position: a deleted row can still read its binding once more.
    private func binding(for set: SessionDetail.LoggedSet) -> Binding<SessionDetail.LoggedSet> {
        Binding {
            exercise.sets.first { $0.id == set.id } ?? set
        } set: { newValue in
            guard let index = exercise.sets.firstIndex(where: { $0.id == set.id }) else { return }
            exercise.sets[index] = newValue
        }
    }

    private func delete(_ id: PersistentIdentifier) {
        withMotion(.standard, reduceMotion: reduceMotion) {
            exercise.sets.removeAll { $0.id == id }
        }
    }
}

/// One logged set: its number, reps and weight, note and time.
struct LoggedSetRow: View {
    let number: Int
    let set: SessionDetail.LoggedSet
    /// Runs when it is tapped. Nil when it can't be.
    var action: (() -> Void)?

    var body: some View {
        ListRow(
            set.text,
            subtitle: set.note.isEmpty ? nil : set.note,
            icon: "\(number).circle",
            value: set.timeText,
            action: action
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(set.accessibilityLabel(number: number))
        .accessibilityAddTraits(action == nil ? [] : .isButton)
        .accessibilityAction { action?() }
    }
}

/// One set in edit mode: steppers for reps and weight, its note, and a delete button.
private struct SetEditRow: View {
    let number: Int
    @Binding var set: SessionDetail.LoggedSet
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(spacing: Spacing.md) {
                Text("Set \(number)")
                    .font(Font.ds.body)
                    .foregroundStyle(Color.ds.text)
                Text(set.timeText)
                    .font(Font.ds.subheadline.monospacedDigit())
                    .foregroundStyle(Color.ds.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(Font.ds.body)
                        .foregroundStyle(Color.ds.destructive)
                        .frame(
                            minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget, alignment: .trailing
                        )
                        .contentShape(.rect)
                }
                .buttonStyle(DSPressButtonStyle())
                .accessibilityLabel("Delete set \(number)")
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: Spacing.md) { steppers }
                VStack(alignment: .leading, spacing: Spacing.md) { steppers }
            }
            NoteField("Note for set \(number)", text: $set.note)
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
    }

    @ViewBuilder private var steppers: some View {
        LabeledControl("Reps") {
            ValueStepper("Set \(number) reps", value: $set.reps, range: 1...999)
        }
        if set.isBodyweight {
            LabeledControl("Weight") {
                Text(WeightText.bodyweight)
                    .font(Font.ds.headline)
                    .foregroundStyle(Color.ds.textSecondary)
                    .frame(minHeight: Spacing.minTapTarget)
            }
        } else {
            LabeledControl("Weight (lb)") {
                ValueStepper("Set \(number) weight in pounds", value: $set.weightOrZero)
            }
        }
    }
}

/// Sets done, total reps and top weight, side by side. Stacked at accessibility text sizes.
struct ExerciseTotalsRow: View {
    let totals: ExerciseTotals

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.md))

        layout {
            number(totals.setsText, label: "Sets")
            number("\(totals.totalReps)", label: "Total reps")
            number(totals.topWeightText, label: "Top weight")
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(totals.accessibilityLabel)
    }

    private func number(_ value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(value)
                .font(Font.ds.headline.monospacedDigit())
                .foregroundStyle(Color.ds.text)
                .contentTransition(Motion.rollingNumber(reduceMotion: reduceMotion))
            Text(label)
                .font(Font.ds.caption)
                .foregroundStyle(Color.ds.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
