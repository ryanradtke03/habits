import SwiftUI

/// "Group 1" above a group in the template editor: a button to remove the group, and a handle to
/// move it. Dragging the title moves it too.
struct TemplateGroupHeader: View {
    let group: TemplateDraft.Group
    let number: Int
    let canMove: Bool
    /// Moves the group one place. Nil when it is already at that end.
    let moveUp: (() -> Void)?
    let moveDown: (() -> Void)?
    let reorder: TemplateReorderController
    let onDrop: () -> Void
    let onRemove: () -> Void

    @State private var isConfirmingRemove = false

    var body: some View {
        HStack(spacing: 0) {
            if canMove {
                title.reorderDrag(.group(group.id), with: reorder, onDrop: onDrop)
            } else {
                title
            }
            removeButton
            if canMove {
                ReorderHandle(label: "Reorder group \(number)", moveUp: moveUp, moveDown: moveDown)
                    .reorderDrag(.group(group.id), with: reorder, onDrop: onDrop)
            }
        }
        // In line with the handles of the exercises.
        .padding(.trailing, Spacing.sm)
    }

    private var title: some View {
        SectionHeader("Group \(number)")
            .frame(minHeight: Spacing.minTapTarget)
    }

    private var removeButton: some View {
        Button {
            if group.exercises.isEmpty { onRemove() } else { isConfirmingRemove = true }
        } label: {
            Image(systemName: "trash")
                .font(Font.ds.body)
                .foregroundStyle(Color.ds.destructive)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(DSPressButtonStyle())
        .accessibilityLabel("Remove group \(number)")
        .confirmationDialog(
            "Remove \(group.trimmedTitle.isEmpty ? "group \(number)" : group.trimmedTitle)?",
            isPresented: $isConfirmingRemove,
            titleVisibility: .visible
        ) {
            Button("Remove group", role: .destructive, action: onRemove)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                group.exercises.count == 1
                    ? "Its exercise goes too. You can still pick it for other groups."
                    : "Its \(group.exercises.count) exercises go too. You can still pick them for other groups.")
        }
        .dsHaptic(.warning, when: isConfirmingRemove)
    }
}
