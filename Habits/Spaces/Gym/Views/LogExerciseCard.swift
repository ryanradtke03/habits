import SwiftData
import SwiftUI

/// What a `LogExerciseCard` can change.
struct LogExerciseActions {
    /// Expands or collapses it.
    var toggle: () -> Void
    /// Logs the next set with these reps, weight and note.
    var log: (Int, Double?, String) -> Void
    /// Opens a logged set to change it, or closes it with nil.
    var openSet: (PersistentIdentifier?) -> Void
    /// Saves a set's reps and weight.
    var setValues: (PersistentIdentifier, Int, Double?) -> Void
    /// Saves a set's note as it is typed.
    var setSetNote: (PersistentIdentifier, String) -> Void
    var deleteSet: (PersistentIdentifier) -> Void
    /// Saves the exercise's note as it is typed.
    var setNote: (String) -> Void
}

/// One exercise while working out: its name, goal, note and how many sets are done. Tapping it
/// expands it to show its totals, every logged set, and the row that logs the next one.
struct LogExerciseCard: View {
    let exercise: SessionDetail.Exercise
    /// What to fill in for the next set. Nil while the exercise is collapsed.
    let prefill: SetPrefill?
    /// The logged set open for changes, if it is one of this exercise's.
    let openSet: PersistentIdentifier?
    let actions: LogExerciseActions

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The set whose Delete button is showing after a swipe.
    @State private var swipedSet: PersistentIdentifier?
    @State private var isEditingNote = false

    private var isExpanded: Bool { prefill != nil }

    var body: some View {
        GroupedSection {
            header
            if let prefill {
                EditableNote(
                    label: "Note for \(exercise.name)", addTitle: "Add exercise note", note: exercise.note,
                    isEditing: $isEditingNote, onSave: actions.setNote
                )
                .padding(.horizontal, Spacing.xl)
                .padding(.vertical, Spacing.xs)
                ExerciseTotalsRow(totals: ExerciseTotals(exercise))
                ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                    if set.id == openSet {
                        SetEditor(number: index + 1, set: set, actions: actions)
                    } else {
                        LoggedSetRow(number: index + 1, set: set) { actions.openSet(set.id) }
                            .swipeToRemove("set \(index + 1)", id: set.id, openRow: $swipedSet) {
                                actions.deleteSet(set.id)
                            }
                            .accessibilityAction(named: "Delete") { actions.deleteSet(set.id) }
                            .transition(Motion.setRowAppear(reduceMotion: reduceMotion))
                    }
                }
                // One set at a time is changed, so there is only one set of steppers.
                if !exercise.sets.contains(where: { $0.id == openSet }) {
                    SetEntryRow(
                        number: exercise.sets.count + 1, prefill: prefill, isBodyweight: exercise.isBodyweight,
                        onLog: actions.log)
                }
            }
        }
    }

    private var header: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: 0))

        return layout {
            Button(action: actions.toggle) {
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
                PillButton("Add Set", systemImage: "plus", action: actions.toggle)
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
                    .contentTransition(Motion.rollingNumber(reduceMotion: reduceMotion))
                    .foregroundStyle(
                        totals.isGoalMet ? AnyShapeStyle(Color.ds.primary) : AnyShapeStyle(Color.ds.textSecondary))
            }
            // When expanded, it can be changed below.
            if !isExpanded, !exercise.note.isEmpty {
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

/// A logged set opened for changes: reps, weight and note. Every change saves as it is made.
private struct SetEditor: View {
    let number: Int
    let set: SessionDetail.LoggedSet
    let actions: LogExerciseActions

    @State private var reps: Int
    @State private var weight: Double?
    @State private var note: String

    init(number: Int, set: SessionDetail.LoggedSet, actions: LogExerciseActions) {
        self.number = number
        self.set = set
        self.actions = actions
        _reps = State(initialValue: set.reps)
        _weight = State(initialValue: set.weight)
        _note = State(initialValue: set.note)
    }

    private var title: some View {
        Text("Set \(number) · \(set.text)")
            .font(Font.ds.headline)
            .foregroundStyle(Color.ds.text)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var time: some View {
        Text(set.timeText)
            .font(Font.ds.subheadline.monospacedDigit())
            .foregroundStyle(Color.ds.textSecondary)
            .lineLimit(1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            // The time goes under the title when they don't fit side by side.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.md) {
                    title
                    time.frame(maxWidth: .infinity, alignment: .trailing)
                }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    title
                    time
                }
            }
            SetValueSteppers(name: "Set \(number)", reps: $reps, weight: $weight, isBodyweight: set.isBodyweight)
            LineNoteField("Note for set \(number)", text: $note)
            PillButton("Done") { actions.openSet(nil) }
                .accessibilityLabel("Done with set \(number)")
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
        .onChange(of: reps) { actions.setValues(set.id, reps, weight) }
        .onChange(of: weight) { actions.setValues(set.id, reps, weight) }
        .onChange(of: note) { actions.setSetNote(set.id, note) }
    }
}
