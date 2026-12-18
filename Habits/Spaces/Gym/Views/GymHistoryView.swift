import SwiftUI

/// The History tab: finished workouts, newest first. A plain list until week grouping lands in 1.5.
struct GymHistoryView: View {
    @Environment(GymStore.self) private var store

    var body: some View {
        let sessions = (try? store.finishedSessions()) ?? []

        ScrollView {
            if sessions.isEmpty {
                EmptyState(
                    "No workouts yet",
                    systemImage: "dumbbell",
                    message: "Finished workouts show up here."
                )
            } else {
                GroupedSection {
                    ForEach(sessions) { session in
                        ListRow(
                            session.title,
                            subtitle: session.createdAt.formatted(date: .abbreviated, time: .omitted)
                        )
                    }
                }
                .padding(Spacing.lg)
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .accessibilityIdentifier("gym-history")
    }
}

#Preview(traits: .sampleData) {
    GymHistoryView()
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
}
