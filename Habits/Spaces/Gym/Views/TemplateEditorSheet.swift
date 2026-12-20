import SwiftUI

/// The sheet that builds or edits a workout template: a title, then groups of exercises.
struct TemplateEditorSheet: View {
    /// The saved template being edited. Nil for a new one.
    private let template: WorkoutTemplate?
    private let onSave: (WorkoutTemplate) -> Void

    @Environment(GymStore.self) private var store

    @State private var draft: TemplateDraft
    /// The draft as it was when the sheet opened.
    @State private var original: TemplateDraft
    /// The group to put the cursor in as soon as it is on screen.
    @State private var newGroup: TemplateDraft.Group.ID?
    /// The group the exercise picker is open for.
    @State private var pickingFor: TemplateDraft.Group?
    /// The exercise the goal editor is open for.
    @State private var settingGoalFor: TemplateDraft.Exercise?
    /// The exercise whose Remove button is showing after a swipe.
    @State private var swipedExercise: TemplateDraft.Exercise.ID?
    @State private var reorder = TemplateReorderController()
    @State private var scrollPosition = ScrollPosition()
    /// The groups and exercises there when Save last found something to fix. Nil before that.
    @State private var checked: Set<UUID>?
    @State private var failedChecks = 0
    /// The sheet is closing: the title now exists, but that isn't an error.
    @State private var isSaved = false
    @State private var saveFailed = false
    @FocusState private var focus: Field?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss

    private enum Field: Hashable {
        case title
        case groupTitle(TemplateDraft.Group.ID)
    }

    /// - Parameters:
    ///   - template: The saved template to edit. Leave it out to make a new one.
    ///   - onSave: Runs with the saved template as the sheet closes.
    init(editing template: WorkoutTemplate? = nil, onSave: @escaping (WorkoutTemplate) -> Void = { _ in }) {
        self.template = template
        self.onSave = onSave
        let draft = template.map(TemplateDraft.init) ?? TemplateDraft()
        _draft = State(initialValue: draft)
        _original = State(initialValue: draft)
    }

    var body: some View {
        SheetScaffold(
            template == nil ? "Create template" : "Edit template",
            hasChanges: template == nil ? !draft.isEmpty : draft != original,
            discarding: template == nil ? "this template" : "changes"
        ) {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    GroupedSection("Title", error: titleError) {
                        TextFieldRow(
                            "Template title", prompt: "CHEST and TRI", text: $draft.title,
                            focus: $focus, equals: .title
                        )
                        // Titles like "TRI" are not typos.
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .accessibilityIdentifier("template-title")
                        .needsFixing(titleError != nil)
                    }
                    if draft.groups.isEmpty {
                        VStack(spacing: 0) {
                            EmptyState(
                                "No groups yet",
                                systemImage: "square.stack.3d.up",
                                message: "Groups hold your exercises, like CHEST or TRI.",
                                actionTitle: "Add Group",
                                action: addGroup
                            )
                            if checked != nil { ErrorNote(TemplateDraft.noGroupsMessage) }
                        }
                    } else {
                        ForEach(Array(draft.groups.enumerated()), id: \.element.id) { index, group in
                            section(for: binding(for: group), number: index + 1)
                        }
                        PillButton("Add Group", systemImage: "plus", action: addGroup)
                    }
                }
                .padding(Spacing.lg)
                .overlay { ReorderOverlay(draft: draft, reorder: reorder) }
                .coordinateSpace(.named(TemplateReorderController.contentSpace))
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .global)
                } action: {
                    reorder.content = $0
                }
            }
            .scrollPosition($scrollPosition)
            .scrollDisabled(reorder.dragged != nil)
            .scrollDismissesKeyboard(.interactively)
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { closeSwipe() }
            }
            .onGeometryChange(for: CGRect.self) {
                $0.frame(in: .global)
            } action: {
                reorder.viewport = $0
            }
            .task(id: reorder.dragged) { await scrollWhileDragging() }
            .dsHaptic(.setLogged, trigger: reorder.target(in: draft)?.target)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
            }
            .dsHaptic(.warning, trigger: failedChecks)
        }
        .alert("Couldn't save the template", isPresented: $saveFailed) {
        } message: {
            Text("Nothing was lost. Try again.")
        }
        // A saved template opens to be read first, so the keyboard stays away.
        .onAppear { if template == nil { focus = .title } }
        .sheet(item: $pickingFor) { group in
            ExercisePickerSheet { add($0, to: group.id) }
        }
        .sheet(item: $settingGoalFor) { exercise in
            GoalEditorSheet(exerciseName: exercise.definition.listName, goal: exercise.goal) { goal in
                draft.setGoal(goal, for: exercise.id)
                settingGoalFor = nil
            }
        }
    }

    private func closeSwipe() {
        withMotion(.quick, reduceMotion: reduceMotion) { swipedExercise = nil }
    }

    private func addGroup() {
        newGroup = draft.addGroup()
    }

    private func pickExercise(for group: TemplateDraft.Group) {
        // Otherwise the keyboard comes back when the picker closes.
        focus = nil
        pickingFor = group
    }

    private func add(_ exercise: ExerciseDef, to group: TemplateDraft.Group.ID) {
        // A second tap while the picker is closing must not add anything.
        guard pickingFor != nil else { return }
        pickingFor = nil
        draft.addExercise(exercise, to: group)
    }

    // MARK: - Reordering

    /// Scrolls while the finger rests near the top or bottom, until the drag ends.
    private func scrollWhileDragging() async {
        guard reorder.dragged != nil else { return }
        focus = nil
        closeSwipe()
        let clock = ContinuousClock()
        var last = clock.now
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(16))
            let now = clock.now
            if let y = reorder.scrollPosition(after: (now - last) / .seconds(1)) { scrollPosition.scrollTo(y: y) }
            last = now
        }
    }

    private func drop(_ item: TemplateReorderController.Item) {
        guard let target = reorder.target(in: draft)?.target else { return }
        withMotion(.standard, reduceMotion: reduceMotion) {
            switch (item, target) {
            case (.exercise(let id), .exercise(let gap)): draft.moveExercise(id, to: gap)
            case (.group(let id), .group(let gap)): draft.moveGroup(id, to: gap)
            default: break
            }
            reorder.end(item)
        }
    }

    /// What VoiceOver's "Move up" or "Move down" does to an exercise. Nil when it can't move.
    private func move(_ exercise: TemplateDraft.Exercise, up upward: Bool) -> (() -> Void)? {
        guard let gap = draft.gap(movingExercise: exercise.id, up: upward) else { return nil }
        return {
            draft.moveExercise(exercise.id, to: gap)
            guard let number = draft.groups.firstIndex(where: { $0.id == gap.group }),
                let place = draft.groups[number].exercises.firstIndex(where: { $0.id == exercise.id })
            else { return }
            let count = draft.groups[number].exercises.count
            announce("Moved to group \(number + 1), \(place + 1) of \(count)")
        }
    }

    private func move(_ group: TemplateDraft.Group, up upward: Bool) -> (() -> Void)? {
        guard let gap = draft.gap(movingGroup: group.id, up: upward) else { return nil }
        return {
            draft.moveGroup(group.id, to: gap)
            guard let place = draft.groups.firstIndex(where: { $0.id == group.id }) else { return }
            announce("Moved to \(place + 1) of \(draft.groups.count)")
        }
    }

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }

    // MARK: - Groups

    private func remove(_ group: TemplateDraft.Group) {
        focus = nil
        withMotion(.standard, reduceMotion: reduceMotion) { draft.removeGroup(group.id) }
    }

    private func remove(_ exercise: TemplateDraft.Exercise) {
        withMotion(.standard, reduceMotion: reduceMotion) { draft.removeExercise(exercise.id) }
        announce("Removed \(exercise.definition.listName)")
    }

    /// Finds the group by ID, not position: a removed one can still read its binding once more.
    private func binding(for group: TemplateDraft.Group) -> Binding<TemplateDraft.Group> {
        Binding {
            draft.groups.first { $0.id == group.id } ?? group
        } set: { newValue in
            guard let index = draft.groups.firstIndex(where: { $0.id == group.id }) else { return }
            draft.groups[index] = newValue
        }
    }

    private func row(for exercise: TemplateDraft.Exercise) -> some View {
        HStack(spacing: 0) {
            ListRow(exercise.definition.listName, subtitle: exercise.goal.text, showsChevron: true) {
                focus = nil
                settingGoalFor = exercise
            }
            .accessibilityAction(named: "Remove") { remove(exercise) }
            // One exercise in one group can't move.
            if draft.groups.count > 1 || (draft.groups.first?.exercises.count ?? 0) > 1 {
                ReorderHandle(
                    label: "Reorder \(exercise.definition.listName)",
                    moveUp: move(exercise, up: true), moveDown: move(exercise, up: false)
                )
                .padding(.trailing, Spacing.sm)
                .reorderDrag(.exercise(exercise.id), with: reorder) { drop(.exercise(exercise.id)) }
            }
        }
        .needsFixing(checked?.contains(exercise.id) == true && !exercise.goal.isComplete)
        .swipeToRemove(exercise.definition.listName, id: exercise.id, openRow: $swipedExercise) { remove(exercise) }
        .opacity(reorder.dragged == .exercise(exercise.id) ? Color.ds.disabledOpacity : 1)
        .reorderFrame(.exercise(exercise.id), in: reorder)
    }

    private func section(for group: Binding<TemplateDraft.Group>, number: Int) -> some View {
        let id = group.wrappedValue.id
        // What is still missing isn't called wrong before Save is tapped.
        let checked = checked ?? []
        let problems = group.wrappedValue.problems.filter { checked.contains(id) || !$0.isMissing }

        return VStack(alignment: .leading, spacing: Spacing.sm) {
            TemplateGroupHeader(
                group: group.wrappedValue,
                number: number,
                // One group alone can't move.
                canMove: draft.groups.count > 1,
                moveUp: move(group.wrappedValue, up: true),
                moveDown: move(group.wrappedValue, up: false),
                reorder: reorder,
                onDrop: { drop(.group(id)) },
                onRemove: { remove(group.wrappedValue) }
            )
            GroupedSection(error: group.wrappedValue.message(checked: checked)) {
                TextFieldRow(
                    "Group \(number) title", prompt: "CHEST", text: group.title,
                    focus: $focus, equals: .groupTitle(id)
                )
                .autocorrectionDisabled()
                .submitLabel(.done)
                .accessibilityIdentifier("group-\(number)-title")
                .needsFixing(problems.contains(.missingTitle) || problems.contains(.titleTooLong))
                TextFieldRow("Group \(number) note", prompt: "Add a note", text: group.note, axis: .vertical)
                    .accessibilityIdentifier("group-\(number)-note")
                    .needsFixing(problems.contains(.noteTooLong))
                ForEach(group.wrappedValue.exercises) { row(for: $0) }
                ListRow("Add Exercise", icon: "plus", action: { pickExercise(for: group.wrappedValue) })
                    .needsFixing(problems.contains(.noExercises))
                    .reorderFrame(.addExercise(id), in: reorder)
            }
        }
        .opacity(reorder.dragged == .group(id) ? Color.ds.disabledOpacity : 1)
        .reorderFrame(.group(id), in: reorder)
        .onAppear {
            guard newGroup == id else { return }
            newGroup = nil
            focus = .groupTitle(id)
        }
    }
}

// MARK: - Saving

extension TemplateEditorSheet {
    private var existingTitles: [String] {
        (try? store.templateTitles(except: template)) ?? []
    }

    /// What to fix in the title. An empty one isn't called wrong before Save is tapped.
    private var titleError: String? {
        if isSaved || (draft.trimmedTitle.isEmpty && checked == nil) { return nil }
        return draft.titleProblem(existingTitles: existingTitles)?.message
    }

    /// Saves and closes, or shows everything that needs fixing and goes to the first of it.
    private func save() {
        // A second tap while the sheet is closing must not save again.
        guard !isSaved else { return }
        if let part = draft.firstPartToFix(existingTitles: existingTitles) {
            checked = draft.partIDs
            failedChecks += 1
            show(part)
            return
        }
        isSaved = true
        do {
            if let template {
                try store.update(template, to: draft)
                onSave(template)
            } else {
                onSave(try store.createTemplate(from: draft))
            }
            dismiss()
        } catch {
            isSaved = false
            saveFailed = true
        }
    }

    private func show(_ part: TemplateDraft.Part) {
        closeSwipe()
        switch part {
        case .title:
            focus = .title
        case .groups:
            focus = nil
            announce(TemplateDraft.noGroupsMessage)
        case .group(let id):
            let problem = draft.groups.first { $0.id == id }?.problems.first
            if problem == .missingTitle || problem == .titleTooLong {
                focus = .groupTitle(id)
            } else {
                focus = nil
                scroll(to: .group(id))
            }
        case .exercise(let id):
            focus = nil
            scroll(to: .exercise(id))
        }
    }

    private func scroll(to part: TemplateReorderController.Part) {
        guard let y = reorder.scrollPosition(showing: part) else { return }
        withMotion(.standard, reduceMotion: reduceMotion) { scrollPosition.scrollTo(y: y) }
    }
}

#Preview("New", traits: .sampleData) {
    TemplateEditorSheet()
        .spaceTheme(.gym)
        .preferredColorScheme(.dark)
}
