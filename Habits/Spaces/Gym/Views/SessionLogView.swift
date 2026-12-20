import SwiftUI

/// The screen used while working out: every group and exercise of an unfinished workout, with a
/// running clock and the Finish button on top.
///
/// Leaving it changes nothing: the workout stays in progress and History offers to resume it.
struct SessionLogView: View {
    let session: Session

    @Environment(GymStore.self) private var store

    @State private var isConfirmingFinish = false
    @State private var saveFailed = false

    var body: some View {
        let detail = SessionDetail(session)

        ScrollView {
            VStack(spacing: Spacing.md) {
                ForEach(detail.groups) { group in
                    SessionGroupHeader(group: group)
                        .padding(.top, group.id == detail.groups.first?.id ? 0 : Spacing.lg)
                    ForEach(group.exercises) { exercise in
                        LogExerciseCard(exercise: exercise)
                    }
                }
            }
            .padding(Spacing.lg)
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Color.ds.bg)
        .navigationTitle(detail.title)
        .navigationSubtitle(detail.startText)
        .toolbar {
            ToolbarItem(placement: .principal) { ElapsedTime(since: detail.startedAt) }
            ToolbarItem(placement: .primaryAction) { finishButton }
        }
        .alert("Couldn't save that", isPresented: $saveFailed) {
        } message: {
            Text("Nothing already logged was lost. Try again.")
        }
        .accessibilityIdentifier("gym-session-log")
    }

    private var finishButton: some View {
        Button {
            isConfirmingFinish = true
        } label: {
            Text("Finish")
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.bg)
        }
        .buttonStyle(.glassProminent)
        .confirmationDialog("Finish this workout?", isPresented: $isConfirmingFinish, titleVisibility: .visible) {
            Button("Finish workout") { save { try store.finish(session) } }
            Button("Keep going", role: .cancel) {}
        }
    }

    /// Runs a change that saves right away, and says so if it fails.
    private func save(_ change: () throws -> Void) {
        do {
            try change()
        } catch {
            saveFailed = true
        }
    }
}

/// How long the workout has been going, counting up.
private struct ElapsedTime: View {
    let since: Date

    var body: some View {
        Text(timerInterval: since...Date.distantFuture, countsDown: false)
            .font(Font.ds.headline.monospacedDigit())
            .foregroundStyle(Color.ds.accent)
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .padding(.horizontal, Spacing.lg)
            .frame(minHeight: Spacing.minTapTarget)
            .dsGlass(interactive: false)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("gym-session-timer")
    }
}

/// A group's title and note, above its exercises.
private struct SessionGroupHeader: View {
    let group: SessionDetail.Group

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            SectionHeader(group.title)
            if !group.note.isEmpty {
                Text(group.note)
                    .font(Font.ds.subheadline)
                    .foregroundStyle(Color.ds.text)
                    .padding(.horizontal, Spacing.xl)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview(traits: .sampleData) {
    @Previewable @Environment(GymStore.self) var store

    NavigationStack {
        if let session = try? store.inProgressSession() {
            SessionLogView(session: session)
                .spaceTheme(.gym)
        }
    }
    .preferredColorScheme(.dark)
}
