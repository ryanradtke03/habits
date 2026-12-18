import SwiftUI

/// The History tab: finished workouts, newest first. A plain list until week grouping lands in 1.5.
struct GymHistoryView: View {
    /// Runs when the empty state's button is tapped. The same action as the + button.
    let onStartWorkout: () -> Void

    @Environment(GymStore.self) private var store
    @Environment(\.openRoute) private var openRoute

    var body: some View {
        let sessions = (try? store.finishedSessions()) ?? []
        let inProgress = try? store.inProgressSession()
        let isEmpty = (try? store.sessionCount()) == 0

        ScrollView {
            if isEmpty {
                EmptyState(
                    "No workouts yet",
                    systemImage: "dumbbell",
                    message: "Start one and it will show up here.",
                    actionTitle: "Start a workout",
                    action: onStartWorkout
                )
            } else {
                VStack(spacing: Spacing.section) {
                    if let inProgress {
                        InProgressCard(session: inProgress) { openRoute(.gymSession(inProgress.uuid)) }
                    }
                    GroupedSection {
                        ForEach(sessions) { session in
                            ListRow(
                                session.title,
                                subtitle: session.createdAt.formatted(date: .abbreviated, time: .omitted)
                            )
                        }
                    }
                }
                .padding(Spacing.lg)
            }
        }
        .defaultScrollAnchor(isEmpty ? .center : .top, for: .alignment)
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .accessibilityIdentifier("gym-history")
    }
}

#Preview(traits: .sampleData) {
    GymHistoryView {}
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
}
