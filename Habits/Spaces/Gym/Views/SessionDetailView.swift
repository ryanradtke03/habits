import SwiftData
import SwiftUI

/// Everything logged in one finished workout: when it was, its note, and each group's exercises and sets.
///
/// The Edit button starts editing. Editing changes a copy; Done saves it and Cancel
/// throws it away.
struct SessionDetailView: View {
    let session: Session

    @Environment(GymStore.self) private var store

    /// The copy being edited. Nil outside edit mode.
    @State private var draft: SessionDetail?
    @State private var confirmingDiscard = false
    @State private var saveFailed = false
    @State private var templateSheet: TemplateSheet?
    /// The groups and exercises at least half on screen. The summary uses the session's own ID.
    @State private var mostlyVisibleItems: [PersistentIdentifier] = []
    /// Every group and exercise with more than a sliver on screen. At large text sizes an
    /// exercise can be taller than the screen, so none may be half visible.
    @State private var visibleItems: [PersistentIdentifier] = []
    @State private var scrollPosition = ScrollPosition(idType: PersistentIdentifier.self)

    private var isEditing: Bool { draft != nil }

    var body: some View {
        let saved = SessionDetail(session)
        let detail = Binding {
            draft ?? saved
        } set: { newValue in
            if isEditing { draft = newValue }
        }

        ScrollView {
            VStack(spacing: Spacing.md) {
                SessionSummary(detail: saved)
                    .id(session.persistentModelID)
                workoutNote(detail.note)
                ForEach(detail.groups) { $group in
                    GroupHeader(group: $group, isEditing: isEditing)
                        .padding(.top, Spacing.lg)
                        .id(group.id)
                    ForEach($group.exercises) { $exercise in
                        ExerciseCard(exercise: $exercise, isEditing: isEditing)
                            .id(exercise.id)
                    }
                }
            }
            .scrollTargetLayout()
            .padding(Spacing.lg)
        }
        .onScrollTargetVisibilityChange(idType: PersistentIdentifier.self, threshold: 0.5) {
            mostlyVisibleItems = $0
        }
        .onScrollTargetVisibilityChange(idType: PersistentIdentifier.self, threshold: 0.1) {
            visibleItems = $0
        }
        .scrollPosition($scrollPosition, anchor: .top)
        .scrollDismissesKeyboard(.interactively)
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Color.ds.bg)
        .navigationTitle(saved.title)
        .navigationBarBackButtonHidden(isEditing)
        .toolbar { toolbar(saved: saved) }
        .sheet(item: $templateSheet) { sheet in
            switch sheet {
            case .edit(let template): TemplateEditorSheet(editing: template)
            case .saveAsTemplate:
                TemplateEditorSheet(templateFrom: session, existingTitles: (try? store.templateTitles()) ?? [])
            }
        }
        .alert("Couldn't save your changes", isPresented: $saveFailed) {
        } message: {
            Text("They are still on this screen. Try again.")
        }
        .accessibilityIdentifier("gym-session")
    }

    @ViewBuilder
    private func workoutNote(_ note: Binding<String>) -> some View {
        if isEditing {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                SectionHeader("Workout note")
                NoteField("Workout note", text: note)
            }
            .padding(.top, Spacing.lg)
        } else if !note.wrappedValue.isEmpty {
            GroupedSection("Workout note") { ListRow(note.wrappedValue) }
                .padding(.top, Spacing.lg)
        }
    }

    @ToolbarContentBuilder
    private func toolbar(saved: SessionDetail) -> some ToolbarContent {
        if isEditing {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    if draft == saved {
                        setDraft(nil)
                    } else {
                        confirmingDiscard = true
                    }
                }
                .discardChangesDialog(isPresented: $confirmingDiscard) { setDraft(nil) }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", action: save)
            }
        } else {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { setDraft(saved) }
            }
            ToolbarItem(placement: .secondaryAction) {
                // A deleted template leaves the workout with no link, so nothing to edit (10.4a).
                if let template = session.template {
                    Button("Edit template", systemImage: "square.and.pencil") { templateSheet = .edit(template) }
                }
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Save as template", systemImage: "square.and.arrow.down.on.square") {
                    templateSheet = .saveAsTemplate
                }
            }
        }
    }

    private func save() {
        guard let draft else { return }
        do {
            try store.update(session, to: draft)
            setDraft(nil)
        } catch {
            saveFailed = true
        }
    }

    /// Enters or leaves edit mode, keeping the same exercise at the top. Rows change height with
    /// the mode, so the same scroll offset would show a different one.
    private func setDraft(_ newDraft: SessionDetail?) {
        let groups = SessionDetail(session).groups
        let items = [session.persistentModelID] + groups.flatMap { [$0.id] + $0.exercises.map(\.id) }
        let place =
            items.first { mostlyVisibleItems.contains($0) } ?? items.first { visibleItems.contains($0) }

        draft = newDraft
        if let place, place != session.persistentModelID {
            scrollPosition.scrollTo(id: place, anchor: .top)
        }
    }
}

/// The template sheets a past workout opens.
private enum TemplateSheet: Identifiable {
    case edit(WorkoutTemplate)
    case saveAsTemplate

    var id: String {
        switch self {
        case .edit(let template): "edit-\(template.uuid)"
        case .saveAsTemplate: "save"
        }
    }
}

/// The date, start time and duration.
private struct SessionSummary: View {
    let detail: SessionDetail

    var body: some View {
        GroupedSection {
            ListRow(
                "Date",
                value: detail.startedAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year())
            )
            ListRow(
                detail.finishedAt == nil ? "Started" : "Time",
                value: SessionHistory.timeRange(from: detail.startedAt, to: detail.finishedAt)
            )
            if let finishedAt = detail.finishedAt {
                ListRow("Duration", value: SessionHistory.duration(from: detail.startedAt, to: finishedAt))
            }
        }
    }
}

/// A group's title and note, above its exercises.
private struct GroupHeader: View {
    @Binding var group: SessionDetail.Group
    let isEditing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: isEditing ? Spacing.sm : Spacing.xs) {
            SectionHeader(group.title)
            if isEditing {
                NoteField("Note for \(group.title)", text: $group.note)
            } else if !group.note.isEmpty {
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
        if let session = try? store.finishedSessions().first {
            SessionDetailView(session: session)
                .spaceTheme(.gym)
        }
    }
    .preferredColorScheme(.dark)
}
