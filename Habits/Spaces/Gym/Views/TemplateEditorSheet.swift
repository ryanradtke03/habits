import SwiftUI

/// The sheet that builds a workout template: a title, then groups of exercises.
struct TemplateEditorSheet: View {
    @State private var draft = TemplateDraft()
    @FocusState private var isTitleFocused: Bool

    var body: some View {
        SheetScaffold("Create template", hasChanges: !draft.isEmpty) {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    GroupedSection("Title") {
                        TextFieldRow("Template title", prompt: "CHEST and TRI", text: $draft.title)
                            .focused($isTitleFocused)
                            // Titles like "TRI" are not typos.
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .accessibilityIdentifier("template-title")
                    }
                    EmptyState(
                        "No groups yet",
                        systemImage: "square.stack.3d.up",
                        message: "Groups hold your exercises, like CHEST or TRI."
                    )
                }
                .padding(Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    // A template needs a group with an exercise, which can't be added yet (5.3, 5.9).
                    Button("Save") {}
                        .disabled(true)
                }
            }
        }
        .onAppear { isTitleFocused = true }
    }
}

#Preview {
    TemplateEditorSheet()
        .spaceTheme(.gym)
        .preferredColorScheme(.dark)
}
