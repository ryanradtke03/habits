import SwiftUI

/// The Library tab: workout templates, most recently used or made first.
struct GymLibraryView: View {
    /// Shows only the templates this finds, if there is a search.
    var search: GymSearch?
    /// Goes up when a template is created. The list then goes to its top, where the new one is.
    var createdCount = 0
    let onEdit: (WorkoutTemplate) -> Void
    /// Runs when "Create template" is tapped, in the list or in the empty state.
    let onCreateTemplate: () -> Void

    @Environment(GymStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @AppStorage(LibrarySection.storageKey) private var section = LibrarySection.templates
    @State private var swipedRow: WorkoutTemplate?
    @State private var deleteFailed = false

    var body: some View {
        switch section {
        case .templates: templatesList
        case .exercises: ExerciseLibraryView(search: search)
        }
    }

    @ViewBuilder private var templatesList: some View {
        let templates = (try? store.templates()) ?? []

        Group {
            if templates.isEmpty {
                emptyState
            } else {
                list(of: templates, canCreate: true)
                    .returnsToTopAfterSearch()
                    .drivesLargeTitle()
                    // A new list starts at its top.
                    .id(createdCount)
            }
        }
        .searchResults(for: search) { search in
            let found = templates.filter(search.matches)
            if found.isEmpty {
                NoSearchResults(search: search)
            } else {
                list(of: found, canCreate: false)
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .alert("Couldn't delete the template", isPresented: $deleteFailed) {
        } message: {
            Text("It is still in your Library. Try again.")
        }
        .accessibilityIdentifier("gym-library")
    }

    private var emptyState: some View {
        ScrollView {
            LibrarySwitch()
                .padding(Spacing.lg)
            EmptyState(
                "No templates yet",
                systemImage: "books.vertical",
                message: "Save a workout plan once and start from it any time.",
                actionTitle: "Create template",
                action: onCreateTemplate
            )
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .drivesLargeTitle()
    }

    private func list(of templates: [WorkoutTemplate], canCreate: Bool) -> some View {
        ScrollView {
            VStack(spacing: Spacing.section) {
                if canCreate {
                    LibrarySwitch()
                    GroupedSection {
                        ListRow("Create template", icon: "plus", action: onCreateTemplate)
                    }
                }
                GroupedSection {
                    ForEach(templates) { template in
                        TemplateRow(template: template, swipedRow: $swipedRow) {
                            onEdit(template)
                        } onDelete: {
                            delete(template)
                        }
                    }
                }
            }
            .padding(Spacing.lg)
        }
        .onScrollPhaseChange { _, phase in
            guard phase == .interacting, swipedRow != nil else { return }
            withMotion(.quick, reduceMotion: reduceMotion) { swipedRow = nil }
        }
    }

    private func delete(_ template: WorkoutTemplate) {
        do {
            try withMotion(.standard, reduceMotion: reduceMotion) { try store.delete(template) }
        } catch {
            deleteFailed = true
        }
    }
}

#Preview(traits: .sampleData) {
    GymLibraryView(onEdit: { _ in }, onCreateTemplate: {})
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
}
