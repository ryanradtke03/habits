import SwiftUI

/// The sheet that builds or edits a workout template: a title, then groups of exercises. It also
/// rearranges the plan of a workout being logged, without the title.
struct TemplateEditorSheet: View {
    /// What the sheet edits.
    enum Target {
        case newTemplate
        case template(WorkoutTemplate)
        case plan(Session)
    }

    let target: Target
    let onSave: (WorkoutTemplate) -> Void

    @Environment(GymStore.self) var store

    @State var draft: TemplateDraft
    /// The draft as it was when the sheet opened.
    @State var original: TemplateDraft
    /// The group to put the cursor in as soon as it is on screen.
    @State private var newGroup: TemplateDraft.Group.ID?
    /// What the exercise picker is open for.
    @State private var pickingFor: PickRequest?
    /// The exercise the goal editor is open for.
    @State private var settingGoalFor: TemplateDraft.Exercise?
    /// The exercise whose Remove button is showing after a swipe.
    @State private var swipedExercise: TemplateDraft.Exercise.ID?
    @State var reorder = TemplateReorderController()
    @State var scrollPosition = ScrollPosition()
    /// The groups and exercises there when Save last found something to fix. Nil before that.
    @State var checked: Set<UUID>?
    @State var failedChecks = 0
    /// The sheet is closing: the title now exists, but that isn't an error.
    @State var isSaved = false
    @State var saveFailed = false
    /// Saving would delete these exercises' logged sets, so it asks first.
    @State var removingSets: [TemplateDraft.Exercise] = []
    @FocusState var focus: Field?

    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.dismiss) var dismiss

    /// An exercise to add: to the end of a group, or as another option next to an exercise.
    struct PickRequest: Identifiable {
        let id = UUID()
        let group: TemplateDraft.Group.ID
        var option: TemplateDraft.Exercise.ID?
    }

    enum Field: Hashable {
        case title
        case groupTitle(TemplateDraft.Group.ID)
    }

    /// - Parameters:
    ///   - template: The saved template to edit. Leave it out to make a new one.
    ///   - onSave: Runs with the saved template as the sheet closes.
    init(editing template: WorkoutTemplate? = nil, onSave: @escaping (WorkoutTemplate) -> Void = { _ in }) {
        self.target = template.map(Target.template) ?? .newTemplate
        self.onSave = onSave
        let draft = template.map(TemplateDraft.init) ?? TemplateDraft()
        _draft = State(initialValue: draft)
        _original = State(initialValue: draft)
    }

    /// Makes a new template from a past workout's groups, exercises and goals (10.4b).
    init(templateFrom session: Session, existingTitles: [String]) {
        self.target = .newTemplate
        self.onSave = { _ in }
        _draft = State(initialValue: TemplateDraft(templateFrom: session, existingTitles: existingTitles))
        _original = State(initialValue: TemplateDraft())
    }

    /// Rearranges the groups, exercises and goals of a workout being logged. Notes and logged sets
    /// stay; removing an exercise with logged sets asks first.
    init(editingPlanOf session: Session) {
        self.target = .plan(session)
        self.onSave = { _ in }
        let draft = TemplateDraft(session)
        _draft = State(initialValue: draft)
        _original = State(initialValue: draft)
    }

    private var isNew: Bool {
        if case .newTemplate = target { true } else { false }
    }

    var isPlan: Bool {
        if case .plan = target { true } else { false }
    }

    var body: some View {
        SheetScaffold(
            sheetTitle,
            hasChanges: isNew ? !draft.isEmpty : draft != original,
            discarding: isNew ? "this template" : "changes"
        ) {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    if !isPlan { titleSection }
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
        .alert(saveFailedTitle, isPresented: $saveFailed) {
        } message: {
            Text("Nothing was lost. Try again.")
        }
        .confirmationDialog(
            removingSetsTitle,
            isPresented: Binding {
                !removingSets.isEmpty
            } set: {
                if !$0 { removingSets = [] }
            },
            titleVisibility: .visible
        ) {
            Button("Remove and save", role: .destructive) { save(confirmed: true) }
            Button("Keep editing", role: .cancel) {}
        } message: {
            Text("Their logged sets are deleted too.")
        }
        // A saved template opens to be read first, so the keyboard stays away.
        .onAppear { if isNew { focus = .title } }
        .sheet(item: $pickingFor) { request in
            ExercisePickerSheet { add($0, for: request) }
        }
        .sheet(item: $settingGoalFor) { exercise in
            GoalEditorSheet(exerciseName: exercise.definition.listName, goal: exercise.goal) { goal in
                draft.setGoal(goal, for: exercise.id)
                settingGoalFor = nil
            }
        }
    }

    private var titleSection: some View {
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
    }

    func closeSwipe() {
        withMotion(.quick, reduceMotion: reduceMotion) { swipedExercise = nil }
    }

    private func addGroup() {
        newGroup = draft.addGroup()
    }

    private func pickExercise(for group: TemplateDraft.Group) {
        // Otherwise the keyboard comes back when the picker closes.
        focus = nil
        pickingFor = PickRequest(group: group.id)
    }

    private func pickOption(alongside exercise: TemplateDraft.Exercise, in group: TemplateDraft.Group.ID) {
        focus = nil
        pickingFor = PickRequest(group: group, option: exercise.id)
    }

    private func add(_ exercise: ExerciseDef, for request: PickRequest) {
        // A second tap while the picker is closing must not add anything.
        guard pickingFor != nil else { return }
        pickingFor = nil
        if let option = request.option {
            draft.addOption(exercise, alongside: option)
        } else {
            draft.addExercise(exercise, to: request.group)
        }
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

    private func row(for exercise: TemplateDraft.Exercise, in group: TemplateDraft.Group.ID) -> some View {
        HStack(spacing: 0) {
            ListRow(exercise.definition.listName, subtitle: exercise.goal.text, showsChevron: true) {
                focus = nil
                settingGoalFor = exercise
            }
            .padding(.leading, exercise.choice == nil ? 0 : Spacing.lg)
            .contextMenu {
                Button("Add Option", systemImage: "arrow.triangle.branch") {
                    pickOption(alongside: exercise, in: group)
                }
            }
            .accessibilityAction(named: "Add option") { pickOption(alongside: exercise, in: group) }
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
                let choiceIDs = group.wrappedValue.exercises.map { $0.choice?.id }
                ForEach(Array(group.wrappedValue.exercises.enumerated()), id: \.element.id) { index, exercise in
                    let slot = ChoicePlan.slot(at: index, choiceIDs: choiceIDs)
                    if let slot, slot.isFirst, let choice = exercise.choice {
                        choiceHeader(choice, count: slot.count)
                    }
                    row(for: exercise, in: id)
                    if let slot, slot.isLast {
                        ListRow("Add Option", icon: "plus") { pickOption(alongside: exercise, in: id) }
                            .padding(.leading, Spacing.lg)
                    }
                }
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

// MARK: - Choices

extension TemplateEditorSheet {
    /// "Pick [1] of 3" above a slot's options, with a stepper for N.
    fileprivate func choiceHeader(_ choice: TemplateDraft.Choice, count: Int) -> some View {
        HStack(spacing: Spacing.md) {
            Label("Pick", systemImage: "arrow.triangle.branch")
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.primary)
            ValueStepper(
                "How many to pick",
                value: Binding {
                    choice.pick
                } set: {
                    draft.setPick($0, for: choice.id)
                },
                range: 1...max(1, count - 1))
            Text("of \(count)")
                .font(Font.ds.headline.monospacedDigit())
                .foregroundStyle(Color.ds.textSecondary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.sm)
    }
}

// MARK: - Reordering

extension TemplateEditorSheet {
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

    func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }
}

#Preview("New", traits: .sampleData) {
    TemplateEditorSheet()
        .spaceTheme(.gym)
        .preferredColorScheme(.dark)
}
