import SwiftUI

/// The History tab: finished workouts, newest first, grouped by week and then by month.
struct GymHistoryView: View {
    /// Shows only the workouts this finds, if there is a search.
    var search: GymSearch?
    /// Runs when a workout, finished or not, is tapped.
    let onOpen: (Session) -> Void
    /// Runs when the empty state's button is tapped. The same action as the + button.
    let onStartWorkout: () -> Void

    @Environment(GymStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// From Settings. Not `@AppStorage`: that redraws History on every write to `UserDefaults`,
    /// which resets an open plan editor in the workout pushed above it.
    @State private var weekStart = WeekStart.stored

    @State private var deleteFailed = false

    var body: some View {
        Group {
            if (try? store.sessionCount()) == 0 {
                emptyState
            } else {
                list(of: (try? store.finishedSessions()) ?? [], inProgress: try? store.inProgressSession())
                    .returnsToTopAfterSearch()
                    .drivesLargeTitle()
            }
        }
        .searchResults(for: search) { search in
            let inProgress = (try? store.inProgressSession()).flatMap { search.matches($0) ? $0 : nil }
            let finished = ((try? store.finishedSessions()) ?? []).filter(search.matches)
            if inProgress == nil, finished.isEmpty {
                NoSearchResults(search: search)
            } else {
                list(of: finished, inProgress: inProgress)
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
            if WeekStart.stored != weekStart { weekStart = WeekStart.stored }
        }
        .alert("Couldn't delete the workout", isPresented: $deleteFailed) {
        } message: {
            Text("It is still in your history. Try again.")
        }
        .accessibilityIdentifier("gym-history")
    }

    private var emptyState: some View {
        ScrollView {
            EmptyState(
                "No workouts yet",
                systemImage: "dumbbell",
                message: "Start one and it will show up here.",
                actionTitle: "Start a workout",
                action: onStartWorkout
            )
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .drivesLargeTitle()
    }

    /// A `List` rather than `GroupedSection`s, because only a `List` has swipe actions. Styled to
    /// look the same.
    private func list(of finished: [Session], inProgress: Session?) -> some View {
        List {
            if let inProgress {
                Section {
                    InProgressCard(session: inProgress) { onOpen(inProgress) }
                        .zoomSource(AppRoute.gymSession(inProgress.uuid))
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
            ForEach(SessionHistory.sections(for: finished, calendar: weekStart.calendar())) { section in
                Section {
                    ForEach(section.sessions) { session in
                        HistoryRow(session: session) {
                            onOpen(session)
                        } onDelete: {
                            delete(session)
                        }
                        .zoomSource(AppRoute.gymSession(session.uuid))
                    }
                } header: {
                    SectionHeader(section.title)
                        .listRowInsets(EdgeInsets())
                        .padding(.bottom, Spacing.sm)
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(Spacing.section)
        .contentMargins(.horizontal, Spacing.lg, for: .scrollContent)
        .contentMargins(.vertical, Spacing.lg, for: .scrollContent)
        .scrollContentBackground(.hidden)
    }

    private func delete(_ session: Session) {
        do {
            try withMotion(.standard, reduceMotion: reduceMotion) { try store.delete(session) }
        } catch {
            deleteFailed = true
        }
    }
}

#Preview(traits: .sampleData) {
    GymHistoryView(onOpen: { _ in }, onStartWorkout: {})
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
}
