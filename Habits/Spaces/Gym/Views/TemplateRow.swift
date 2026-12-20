import SwiftUI

/// One template in the Library: opens the editor on tap, and asks before a swipe deletes it.
struct TemplateRow: View {
    let template: WorkoutTemplate
    /// The row whose Remove button is showing, shared by all rows.
    @Binding var swipedRow: WorkoutTemplate?
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var isConfirmingDelete = false

    var body: some View {
        ListRow(template.title, showsChevron: true, action: onEdit)
            .accessibilityAction(named: "Delete") { isConfirmingDelete = true }
            .swipeToRemove(template.title, id: template, openRow: $swipedRow) { isConfirmingDelete = true }
            .confirmationDialog(
                "Delete \(template.title)?", isPresented: $isConfirmingDelete, titleVisibility: .visible
            ) {
                Button("Delete template", role: .destructive, action: onDelete)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Past workouts stay in your history. This cannot be undone.")
            }
            .dsHaptic(.warning, when: isConfirmingDelete)
    }
}
