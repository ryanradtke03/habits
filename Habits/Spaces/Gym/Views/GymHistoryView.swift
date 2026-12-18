import SwiftData
import SwiftUI

/// The History tab: finished workouts, newest first, grouped by week and then by month.
struct GymHistoryView: View {
    /// Runs when the empty state's button is tapped. The same action as the + button.
    let onStartWorkout: () -> Void

    @Environment(GymStore.self) private var store
    @Environment(\.openRoute) private var openRoute
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The workout whose delete confirmation is showing.
    @State private var deleteCandidate: PersistentIdentifier?
    @State private var deleteFailed = false

    var body: some View {
        Group {
            if (try? store.sessionCount()) == 0 {
                emptyState
            } else {
                history
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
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
    }

    /// A `List` rather than `GroupedSection`s, because only a `List` has swipe actions. Styled to
    /// look the same.
    private var history: some View {
        List {
            if let inProgress = try? store.inProgressSession() {
                Section {
                    InProgressCard(session: inProgress) { openRoute(.gymSession(inProgress.uuid)) }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
            ForEach(SessionHistory.sections(for: (try? store.finishedSessions()) ?? [])) { section in
                Section {
                    ForEach(section.sessions) { session in
                        row(for: session)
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

    private func row(for session: Session) -> some View {
        ListRow(
            session.title,
            subtitle: session.createdAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()),
            value: SessionHistory.duration(of: session),
            showsChevron: true
        ) {
            openRoute(.gymSession(session.uuid))
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.ds.fill)
        .listRowSeparatorTint(Color.ds.separator)
        .alignmentGuide(.listRowSeparatorLeading) { _ in Spacing.xl }
        .alignmentGuide(.listRowSeparatorTrailing) { $0.width }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // Not `role: .destructive`: that removes the row before the question is answered.
            Button("Delete", systemImage: "trash") { deleteCandidate = session.persistentModelID }
                .tint(Color.ds.destructive)
        }
        .confirmationDialog(
            "Delete this workout?",
            isPresented: isConfirmingDelete(of: session),
            titleVisibility: .visible
        ) {
            Button("Delete workout", role: .destructive) { delete(session) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its sets and notes are deleted too. This cannot be undone.")
        }
        .dsHaptic(.warning, when: deleteCandidate == session.persistentModelID)
    }

    private func isConfirmingDelete(of session: Session) -> Binding<Bool> {
        let id = session.persistentModelID
        return Binding {
            deleteCandidate == id
        } set: { isPresented in
            if !isPresented, deleteCandidate == id { deleteCandidate = nil }
        }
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
    GymHistoryView {}
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
}
