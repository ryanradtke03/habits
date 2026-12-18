import SwiftUI

/// One finished workout in the History list: opens on tap, and asks before a swipe deletes it.
struct HistoryRow: View {
    let session: Session
    let onOpen: () -> Void
    let onDelete: () -> Void

    @State private var isConfirmingDelete = false

    var body: some View {
        ListRow(
            session.title,
            subtitle: session.createdAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()),
            value: SessionHistory.duration(of: session),
            showsChevron: true,
            action: onOpen
        )
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.ds.fill)
        .listRowSeparatorTint(Color.ds.separator)
        .alignmentGuide(.listRowSeparatorLeading) { _ in Spacing.xl }
        .alignmentGuide(.listRowSeparatorTrailing) { $0.width }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // Not `role: .destructive`: that removes the row before the question is answered.
            Button("Delete", systemImage: "trash") { isConfirmingDelete = true }
                .tint(Color.ds.destructive)
        }
        .confirmationDialog("Delete this workout?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete workout", role: .destructive, action: onDelete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its sets and notes are deleted too. This cannot be undone.")
        }
        .dsHaptic(.warning, when: isConfirmingDelete)
    }
}
