import SwiftUI

/// The History tab: finished workouts, newest first, grouped by week and then by month.
struct GymHistoryView: View {
    /// Runs when the empty state's button is tapped. The same action as the + button.
    let onStartWorkout: () -> Void

    @Environment(GymStore.self) private var store
    @Environment(\.openRoute) private var openRoute

    var body: some View {
        let sections = SessionHistory.sections(for: (try? store.finishedSessions()) ?? [])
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
                // Lazy, so a long history only builds the weeks and months near the screen.
                LazyVStack(spacing: Spacing.section) {
                    if let inProgress {
                        InProgressCard(session: inProgress) { openRoute(.gymSession(inProgress.uuid)) }
                    }
                    ForEach(sections) { section in
                        GroupedSection(section.title) {
                            ForEach(section.sessions) { session in
                                row(for: session)
                            }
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

    private func row(for session: Session) -> some View {
        ListRow(
            session.title,
            subtitle: session.createdAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()),
            value: SessionHistory.duration(of: session),
            showsChevron: true
        ) {
            openRoute(.gymSession(session.uuid))
        }
    }
}

#Preview(traits: .sampleData) {
    GymHistoryView {}
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
}
