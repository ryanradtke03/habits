import SwiftUI

/// The sheet that builds a workout template: a title, then groups of exercises.
struct TemplateEditorSheet: View {
    @Environment(GymStore.self) private var store

    @State private var draft = TemplateDraft()
    /// The group to put the cursor in as soon as it is on screen.
    @State private var newGroup: TemplateDraft.Group.ID?
    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case title
        case groupTitle(TemplateDraft.Group.ID)
    }

    var body: some View {
        SheetScaffold("Create template", hasChanges: !draft.isEmpty) {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    GroupedSection("Title", error: titleError) {
                        TextFieldRow("Template title", prompt: "CHEST and TRI", text: $draft.title)
                            .focused($focus, equals: .title)
                            // Titles like "TRI" are not typos.
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .accessibilityIdentifier("template-title")
                    }
                    if draft.groups.isEmpty {
                        EmptyState(
                            "No groups yet",
                            systemImage: "square.stack.3d.up",
                            message: "Groups hold your exercises, like CHEST or TRI.",
                            actionTitle: "Add Group",
                            action: addGroup
                        )
                    } else {
                        ForEach(Array($draft.groups.enumerated()), id: \.element.id) { index, $group in
                            section(for: $group, number: index + 1)
                        }
                        PillButton("Add Group", systemImage: "plus", action: addGroup)
                    }
                }
                .padding(Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    // A template needs a group with an exercise, which can't be added yet (5.4a, 5.9).
                    Button("Save") {}
                        .disabled(true)
                }
            }
        }
        .onAppear { focus = .title }
    }

    private func addGroup() {
        newGroup = draft.addGroup()
    }

    private func section(for group: Binding<TemplateDraft.Group>, number: Int) -> some View {
        let id = group.wrappedValue.id
        // A title still missing isn't called wrong before the user gets to it.
        let problem = group.wrappedValue.problems.first { $0 != .missingTitle }

        return GroupedSection("Group \(number)", error: problem?.message) {
            TextFieldRow("Group \(number) title", prompt: "CHEST", text: group.title)
                .focused($focus, equals: .groupTitle(id))
                .autocorrectionDisabled()
                .submitLabel(.done)
                .accessibilityIdentifier("group-\(number)-title")
            TextFieldRow("Group \(number) note", prompt: "Add a note", text: group.note, axis: .vertical)
                .accessibilityIdentifier("group-\(number)-note")
            // Opens the exercise picker from 5.4a on.
            ListRow("Add Exercise", icon: "plus", action: {})
                .disabled(true)
        }
        .onAppear {
            guard newGroup == id else { return }
            newGroup = nil
            focus = .groupTitle(id)
        }
    }

    /// What to fix in the typed title. An empty one isn't called wrong before the user gets to it.
    private var titleError: String? {
        guard !draft.trimmedTitle.isEmpty else { return nil }
        let titles = ((try? store.templates()) ?? []).map(\.title)
        return draft.titleProblem(existingTitles: titles)?.message
    }
}

#Preview(traits: .sampleData) {
    TemplateEditorSheet()
        .spaceTheme(.gym)
        .preferredColorScheme(.dark)
}
