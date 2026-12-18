import SwiftUI

/// One session, read-only. A placeholder so deep links have somewhere to land; the real
/// logging screen replaces it in M6.
struct GymSessionView: View {
    let sessionID: UUID

    @Environment(GymStore.self) private var store
    @Environment(\.spaceTheme) private var theme

    var body: some View {
        if let session = try? store.session(id: sessionID) {
            List {
                Section {
                    LabeledContent("Started", value: session.createdAt.formatted(date: .abbreviated, time: .shortened))
                    LabeledContent("Status", value: session.status == .inProgress ? "In progress" : "Finished")
                        .foregroundStyle(session.status == .inProgress ? theme.accent : .primary)
                }
                ForEach(session.orderedGroups) { group in
                    Section(group.title) {
                        ForEach(group.orderedExercises) { exercise in
                            LabeledContent(
                                exercise.exerciseDef?.displayName ?? "Exercise",
                                value: "\(exercise.sets.count) of \(exercise.goalSets) sets"
                            )
                        }
                    }
                }
            }
            .navigationTitle(session.title)
        } else {
            ContentUnavailableView(
                "Workout not found",
                systemImage: "questionmark.circle",
                description: Text("This workout may have been deleted.")
            )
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
