import SwiftUI

/// Everything logged in one workout: when it was, its note, and each group's exercises and sets.
struct SessionDetailView: View {
    let detail: SessionDetail

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.md) {
                summary
                if !detail.note.isEmpty {
                    GroupedSection("Workout note") { ListRow(detail.note) }
                        .padding(.top, Spacing.lg)
                }
                ForEach(detail.groups) { group in
                    GroupHeader(group: group)
                        .padding(.top, Spacing.lg)
                    ForEach(group.exercises) { exercise in
                        ExerciseCard(exercise: exercise)
                    }
                }
            }
            .padding(Spacing.lg)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Color.ds.bg)
        .navigationTitle(detail.title)
        .accessibilityIdentifier("gym-session")
    }

    private var summary: some View {
        GroupedSection {
            ListRow(
                "Date",
                value: detail.startedAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year())
            )
            ListRow("Started", value: detail.startedAt.formatted(date: .omitted, time: .shortened))
            if let finishedAt = detail.finishedAt {
                ListRow("Duration", value: SessionHistory.duration(from: detail.startedAt, to: finishedAt))
            }
            if detail.status == .inProgress {
                ListRow("Status", value: "In progress")
            }
        }
    }
}

/// A group's title and note, above its exercises.
private struct GroupHeader: View {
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

/// One exercise: its name, goal and note, then every logged set.
private struct ExerciseCard: View {
    let exercise: SessionDetail.Exercise

    var body: some View {
        GroupedSection {
            header
            if exercise.sets.isEmpty {
                ListRow("No sets logged")
            }
            ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                ListRow(
                    set.text,
                    subtitle: set.note.isEmpty ? nil : set.note,
                    icon: "\(index + 1).circle",
                    value: set.timeText
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(set.accessibilityLabel(number: index + 1))
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(exercise.name)
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.text)
                .accessibilityAddTraits(.isHeader)
            Text(exercise.goalText)
                .font(Font.ds.subheadline.monospacedDigit())
                .foregroundStyle(Color.ds.textSecondary)
            if !exercise.note.isEmpty {
                Text(exercise.note)
                    .font(Font.ds.subheadline)
                    .foregroundStyle(Color.ds.text)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
    }
}

#Preview(traits: .sampleData) {
    @Previewable @Environment(GymStore.self) var store

    NavigationStack {
        if let session = try? store.finishedSessions().first {
            SessionDetailView(detail: SessionDetail(session))
                .spaceTheme(.gym)
        }
    }
    .preferredColorScheme(.dark)
}
