import SwiftData
import SwiftUI

/// Where an exercise picked with "Add Exercise" goes.
enum AddExerciseTarget: Hashable, Identifiable {
    case group(PersistentIdentifier, title: String)
    /// A group made with the exercise, with this title.
    case newGroup(String)

    var id: Self { self }

    var groupTitle: String {
        switch self {
        case .group(_, let title), .newGroup(let title): title
        }
    }
}

/// The floating bar at the bottom of the workout screen: "Add Exercise" and "Edit plan". While the
/// keyboard is up it only offers to hide it, since the number pad has no key for that.
struct SessionPlanBar: View {
    let groups: [SessionDetail.Group]
    let isKeyboardUp: Bool
    let onAdd: (AddExerciseTarget) -> Void
    let onNewGroup: () -> Void
    let onEditPlan: (() -> Void)?

    var body: some View {
        HStack(spacing: Spacing.md) {
            if isKeyboardUp {
                Spacer()
                GlassIconButton("keyboard.chevron.compact.down", accessibilityLabel: "Hide keyboard") {
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            } else {
                addMenu
                Spacer()
                if let onEditPlan {
                    GlassIconButton("list.bullet", accessibilityLabel: "Edit plan", action: onEditPlan)
                        .accessibilityIdentifier("gym-edit-plan")
                }
            }
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.bottom, Spacing.sm)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var addMenu: some View {
        Menu {
            Section("Add to") {
                ForEach(groups) { group in
                    Button(group.title) { onAdd(.group(group.id, title: group.title)) }
                }
            }
            Button("New group…", systemImage: "plus.rectangle.on.rectangle", action: onNewGroup)
        } label: {
            Label("Add Exercise", systemImage: "plus")
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.text)
                .padding(.horizontal, Spacing.xl)
                .frame(minHeight: Spacing.minTapTarget)
                .contentShape(Radius.pill)
                .dsGlass()
        }
        // Groups in workout order, top to bottom, though the menu opens upward.
        .menuOrder(.fixed)
    }
}

/// Picking an exercise for the workout: a title for a new group first if needed, then the
/// exercise, then its goal, starting from the last one used for it. Nothing is added until the
/// goal is done.
struct AddExerciseFlow: ViewModifier {
    let session: Session
    /// The picker is open while this is set.
    @Binding var target: AddExerciseTarget?
    @Binding var isNamingGroup: Bool
    /// Runs with the new exercise once it is saved.
    let onAdded: (PersistentIdentifier) -> Void

    @Environment(GymStore.self) private var store

    @State private var newGroupTitle = ""
    /// The exercise picked, until the picker has closed.
    @State private var picked: PickedExercise?
    /// The exercise the goal editor is open for.
    @State private var settingGoal: PickedExercise?
    @State private var saveFailed = false

    struct PickedExercise: Identifiable {
        let id = UUID()
        let definition: ExerciseDef
        let target: AddExerciseTarget
    }

    func body(content: Content) -> some View {
        content
            .alert("New group", isPresented: $isNamingGroup) {
                TextField("Group title", text: $newGroupTitle)
                    .autocorrectionDisabled()
                    .onChange(of: newGroupTitle) {
                        let limit = TemplateDraft.Group.maxTitleLength
                        if newGroupTitle.count > limit { newGroupTitle = String(newGroupTitle.prefix(limit)) }
                    }
                Button("Cancel", role: .cancel) { newGroupTitle = "" }
                Button("Next") {
                    target = .newGroup(newGroupTitle.trimmed)
                    newGroupTitle = ""
                }
                .disabled(newGroupTitle.trimmed.isEmpty)
            } message: {
                Text("Then pick its first exercise.")
            }
            .sheet(item: $target) {
                // The goal editor opens once the picker is gone.
                settingGoal = picked
                picked = nil
            } content: { target in
                ExercisePickerSheet { definition in
                    // A second tap while the picker is closing must not pick again.
                    guard self.target != nil else { return }
                    picked = PickedExercise(definition: definition, target: target)
                    self.target = nil
                }
            }
            .sheet(item: $settingGoal) { picked in
                GoalEditorSheet(
                    exerciseName: picked.definition.listName, goal: store.suggestedGoal(for: picked.definition)
                ) { goal in
                    add(picked, goal: goal)
                    settingGoal = nil
                }
            }
            .alert("Couldn't add the exercise", isPresented: $saveFailed) {
            } message: {
                Text("Nothing already logged was lost. Try again.")
            }
    }

    private func add(_ picked: PickedExercise, goal: TemplateDraft.Goal) {
        do {
            let exercise: SessionExercise
            switch picked.target {
            case .group(let id, _):
                guard let group: SessionGroup = store.model(id) else { return }
                exercise = try store.addExercise(picked.definition, goal: goal, to: group)
            case .newGroup(let title):
                exercise = try store.addExercise(picked.definition, goal: goal, toNewGroup: title, in: session)
            }
            onAdded(exercise.persistentModelID)
        } catch {
            saveFailed = true
        }
    }
}
