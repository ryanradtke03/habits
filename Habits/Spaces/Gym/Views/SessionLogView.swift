import SwiftData
import SwiftUI

/// The screen used while working out: every group and exercise of an unfinished workout, with a
/// running clock and the Finish button on top.
///
/// Leaving it changes nothing: the workout stays in progress and History offers to resume it.
struct SessionLogView: View {
    let session: Session
    /// Runs once the workout is finished and saved.
    var onFinished: () -> Void = {}

    @Environment(GymStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.zoomNamespace) private var zoomNamespace

    /// The one exercise that is open.
    @State private var expanded: PersistentIdentifier?
    /// The logged set open for changes, in the open exercise.
    @State private var openSet: PersistentIdentifier?
    @State private var scrollPosition = ScrollPosition(idType: PersistentIdentifier.self)
    /// The number pad is opening for the next set's reps or weight.
    @State private var isOpeningNumberPad = false
    /// Goes up with every set logged, for the haptic.
    @State private var loggedCount = 0
    @State private var isConfirmingFinish = false
    /// The exercise picker is open for this group.
    @State private var addingTo: AddExerciseTarget?
    @State private var isNamingGroup = false
    @State private var isKeyboardUp = false
    @State private var isEditingPlan = false
    @State private var saveFailed = false

    var body: some View {
        let detail = SessionDetail(session, noteRevision: store.noteRevision)

        ScrollView {
            VStack(spacing: Spacing.md) {
                ForEach(detail.groups) { group in
                    SessionGroupHeader(group: group) { note in
                        guard let model: SessionGroup = store.model(group.id) else { return }
                        save { try store.setNote(note, on: model) }
                    }
                    .padding(.top, group.id == detail.groups.first?.id ? 0 : Spacing.lg)
                    let choiceIDs = group.exercises.map(\.choiceID)
                    ForEach(Array(group.exercises.enumerated()), id: \.element.id) { index, exercise in
                        if let slot = ChoicePlan.slot(at: index, choiceIDs: choiceIDs), slot.isFirst {
                            ChoiceSlotLabel(pick: exercise.choicePick, count: slot.count)
                        }
                        let isSpare = ChoicePlan.isSpare(at: index, in: group.exercises)
                        LogExerciseCard(
                            exercise: exercise, prefill: prefill(for: exercise.id), openSet: openSet,
                            actions: actions(for: exercise.id)
                        )
                        .opacity(isSpare && prefill(for: exercise.id) == nil ? Color.ds.spareOpacity : 1)
                        .accessibilityHint(isSpare ? "Optional. Enough options in this choice are done." : "")
                        .id(exercise.id)
                    }
                }
                WorkoutNoteSection(note: detail.note) { note in save { try store.setNote(note, on: session) } }
                    .padding(.top, Spacing.lg)
            }
            .scrollTargetLayout()
            .padding(Spacing.lg)
        }
        .scrollPosition($scrollPosition)
        .scrollDismissesKeyboard(.interactively)
        .environment(\.isOpeningNumberPad, $isOpeningNumberPad)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
            guard isOpeningNumberPad else { return }
            isOpeningNumberPad = false
            showLogButton()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            isKeyboardUp = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            isKeyboardUp = false
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .safeAreaBar(edge: .bottom) {
            SessionPlanBar(
                groups: detail.groups, isKeyboardUp: isKeyboardUp,
                onAdd: { addingTo = $0 }, onNewGroup: { isNamingGroup = true },
                onEditPlan: { isEditingPlan = true }
            )
        }
        .modifier(
            AddExerciseFlow(session: session, target: $addingTo, isNamingGroup: $isNamingGroup) { added in
                expanded = nil
                toggle(added)
            }
        )
        .sheet(isPresented: $isEditingPlan) {
            TemplateEditorSheet(editingPlanOf: session)
        }
        .background(Color.ds.bg)
        .navigationTitle(detail.title)
        .toolbar {
            // Not `navigationSubtitle`, which would also show it under the clock.
            ToolbarItem(placement: .largeSubtitle) {
                Text(detail.startText)
                    .font(Font.ds.subheadline)
                    .foregroundStyle(Color.ds.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ToolbarItem(placement: .principal) { ElapsedTime(since: detail.startedAt) }
            // The summary sheet grows out of the whole glass button (L8). Marking the toolbar item,
            // not the button inside it, keeps the morph smooth.
            if let zoomNamespace {
                ToolbarItem(placement: .primaryAction) { finishButton }
                    .matchedTransitionSource(id: WorkoutSummarySheet.zoomID(for: session), in: zoomNamespace)
            } else {
                ToolbarItem(placement: .primaryAction) { finishButton }
            }
        }
        .dsHaptic(.setLogged, trigger: loggedCount)
        .alert("Couldn't save that", isPresented: $saveFailed) {
        } message: {
            Text("Nothing already logged was lost. Try again.")
        }
        .accessibilityIdentifier("gym-session-log")
    }

    private func model(_ id: PersistentIdentifier) -> SessionExercise? {
        session.groups.flatMap(\.exercises).first { $0.persistentModelID == id }
    }

    private func prefill(for id: PersistentIdentifier) -> SetPrefill? {
        id == expanded ? model(id).map { SetPrefill(for: $0) } : nil
    }

    private func actions(for id: PersistentIdentifier) -> LogExerciseActions {
        LogExerciseActions(
            toggle: { toggle(id) },
            log: { reps, weight, note in log(reps, weight, note, on: id) },
            openSet: { set in withMotion(.standard, reduceMotion: reduceMotion) { openSet = set } },
            setValues: { set, reps, weight in
                guard let set: SetEntry = store.model(set) else { return }
                save { try store.update(set, reps: reps, weight: weight) }
            },
            setSetNote: { set, note in
                guard let set: SetEntry = store.model(set) else { return }
                save { try store.setNote(note, on: set) }
            },
            deleteSet: { id in
                guard let set: SetEntry = store.model(id) else { return }
                save {
                    try withMotion(.standard, reduceMotion: reduceMotion) { try store.delete(set) }
                    if openSet == id { openSet = nil }
                }
            },
            setNote: { note in
                guard let exercise = model(id) else { return }
                save { try store.setNote(note, on: exercise) }
            }
        )
    }

    /// Opens an exercise and closes the one that was open, or closes it if it is the open one.
    private func toggle(_ id: PersistentIdentifier) {
        withMotion(.standard, reduceMotion: reduceMotion) {
            expanded = expanded == id ? nil : id
            openSet = nil
            // Closing one above moves the rest up, so make sure the open one is on screen.
            if expanded != nil { scrollPosition.scrollTo(id: id) }
        }
    }

    /// Scrolls the end of the open exercise, where the Log button is, above the number pad.
    private func showLogButton() {
        guard let expanded else { return }
        withMotion(.standard, reduceMotion: reduceMotion) {
            scrollPosition.scrollTo(id: expanded, anchor: .bottom)
        }
    }

    private func log(_ reps: Int, _ weight: Double?, _ note: String, on id: PersistentIdentifier) {
        guard let exercise = model(id) else { return }
        save {
            try withMotion(.bounce, reduceMotion: reduceMotion) {
                _ = try store.logNextSet(on: exercise, reps: reps, weight: weight, note: note)
            }
            loggedCount += 1
            closeKeyboard()
        }
    }

    private func closeKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private var finishButton: some View {
        Button {
            if SessionDetail(session).setsRemaining > 0 {
                isConfirmingFinish = true
            } else {
                finish()
            }
        } label: {
            Text("Finish")
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.bg)
        }
        .buttonStyle(.glassProminent)
        .confirmationDialog(
            "Finish with sets remaining?", isPresented: $isConfirmingFinish, titleVisibility: .visible
        ) {
            Button("Finish workout", action: finish)
            Button("Keep going", role: .cancel) {}
        } message: {
            let remaining = SessionDetail(session).setsRemaining
            Text("\(remaining) goal \(remaining == 1 ? "set isn't" : "sets aren't") logged yet.")
        }
    }

    private func finish() {
        closeKeyboard()
        save {
            try store.finish(session)
            onFinished()
        }
    }

    /// Runs a change that saves right away, and says so if it fails.
    private func save(_ change: () throws -> Void) {
        do {
            try change()
        } catch {
            saveFailed = true
        }
    }
}

/// How long the workout has been going, counting up.
private struct ElapsedTime: View {
    let since: Date

    var body: some View {
        Text(timerInterval: since...Date.distantFuture, countsDown: false)
            .font(Font.ds.headline.monospacedDigit())
            .foregroundStyle(Color.ds.accent)
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .padding(.horizontal, Spacing.lg)
            .frame(minHeight: Spacing.minTapTarget)
            .dsGlass(interactive: false)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("gym-session-timer")
    }
}

/// The note for the whole workout, under its last exercise. It saves as it is typed.
private struct WorkoutNoteSection: View {
    /// What is saved now.
    let note: String
    let onSave: (String) -> Void

    /// Exactly what was typed. What is saved has no spaces or lines around it.
    @State private var text: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader("Workout note")
            NoteField(
                "Workout note",
                text: Binding {
                    text ?? note
                } set: {
                    text = $0
                    onSave($0)
                })
        }
    }
}

/// A group's title and note, above its exercises. The note can be added or changed in place.
private struct SessionGroupHeader: View {
    let group: SessionDetail.Group
    /// Saves the note as it is typed.
    let onSaveNote: (String) -> Void

    @State private var isEditingNote = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeader(group.title) {
                if group.note.isEmpty && !isEditingNote {
                    Button("Add note") { isEditingNote = true }
                        .foregroundStyle(Color.ds.primary)
                        .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget, alignment: .trailing)
                        .contentShape(.rect)
                        .accessibilityLabel("Add a note to \(group.title)")
                }
            }
            .frame(minHeight: Spacing.minTapTarget)
            EditableNote(
                label: "Note for \(group.title)", addTitle: nil, note: group.note, isEditing: $isEditingNote,
                onSave: onSaveNote
            )
            .padding(.horizontal, isEditingNote ? 0 : Spacing.xl)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview(traits: .sampleData) {
    @Previewable @Environment(GymStore.self) var store

    NavigationStack {
        if let session = try? store.inProgressSession() {
            SessionLogView(session: session)
                .spaceTheme(.gym)
        }
    }
    .preferredColorScheme(.dark)
}
