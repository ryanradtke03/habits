import SwiftUI

/// The Library tab: workout templates, most recently used or made first.
struct GymLibraryView: View {
    /// Shows only the templates this finds, if there is a search.
    var search: GymSearch?
    /// The template just created. The list goes to its top, where that one is.
    var newTemplate: WorkoutTemplate?
    let onEdit: (WorkoutTemplate) -> Void
    /// Runs when "Create template" is tapped, in the list or in the empty state.
    let onCreateTemplate: () -> Void

    @Environment(GymStore.self) private var store

    var body: some View {
        let templates = (try? store.templates()) ?? []

        Group {
            if templates.isEmpty {
                emptyState
            } else {
                list(of: templates, canCreate: true)
                    .returnsToTopAfterSearch()
                    // A new list starts at its top.
                    .id(newTemplate)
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
        .accessibilityIdentifier("gym-library")
    }

    private var emptyState: some View {
        ScrollView {
            EmptyState(
                "No templates yet",
                systemImage: "books.vertical",
                message: "Save a workout plan once and start from it any time.",
                actionTitle: "Create template",
                action: onCreateTemplate
            )
        }
        .defaultScrollAnchor(.center, for: .alignment)
    }

    private func list(of templates: [WorkoutTemplate], canCreate: Bool) -> some View {
        ScrollView {
            VStack(spacing: Spacing.section) {
                if canCreate {
                    GroupedSection {
                        ListRow("Create template", icon: "plus", action: onCreateTemplate)
                    }
                }
                GroupedSection {
                    ForEach(templates) { template in
                        ListRow(template.title, showsChevron: true) { onEdit(template) }
                    }
                }
            }
            .padding(Spacing.lg)
        }
    }
}

#Preview(traits: .sampleData) {
    GymLibraryView(onEdit: { _ in }, onCreateTemplate: {})
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
}
