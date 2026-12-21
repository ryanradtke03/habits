import SwiftUI

/// One session, found by its ID: from a History row, Resume or a link. An unfinished one opens for
/// logging, a finished one to look back at.
struct GymSessionView: View {
    let sessionID: UUID

    @Environment(GymStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage(GymTab.storageKey) private var gymTab = GymTab.initial

    /// The workout just finished here, while its summary is open.
    @State private var finished: Session?
    /// True once the workout was finished on this screen. It then keeps showing the workout as it was
    /// logged until it closes, so the finished-workout page doesn't flash on the way back to History.
    @State private var finishedHere = false

    var body: some View {
        if let session = try? store.session(id: sessionID) {
            Group {
                switch session.status {
                // The summary is shown here: once finished, this screen shows the finished workout.
                case .inProgress,
                    .finished where finishedHere:
                    SessionLogView(session: session) {
                        finishedHere = true
                        finished = session
                    }
                case .finished: SessionDetailView(session: session)
                }
            }
            .sheet(item: $finished) {
                // Back to History, where the workout is now the newest row.
                gymTab = .history
                dismiss()
            } content: { session in
                WorkoutSummarySheet(session: session)
                    .zoomTransition(from: WorkoutSummarySheet.zoomID(for: session))
            }
            .dsHaptic(.finish, when: finished != nil)
        } else {
            ScrollView {
                EmptyState(
                    "Workout not found",
                    systemImage: "questionmark.circle",
                    message: "This workout may have been deleted."
                )
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .background(Color.ds.bg)
            .navigationTitle("Workout")
        }
    }
}

#Preview(traits: .sampleData) {
    NavigationStack {
        GymSessionView(sessionID: SampleData.inProgressSessionID)
            .spaceTheme(.gym)
    }
    .preferredColorScheme(.dark)
}

#Preview("Not found", traits: .sampleData) {
    NavigationStack {
        GymSessionView(sessionID: UUID())
    }
    .preferredColorScheme(.dark)
}
