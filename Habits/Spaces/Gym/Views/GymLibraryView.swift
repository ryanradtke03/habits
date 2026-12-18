import SwiftUI

/// The Library tab: workout templates, most recently used first.
struct GymLibraryView: View {
    /// Runs when the empty state's button is tapped.
    let onCreateTemplate: () -> Void

    @Environment(GymStore.self) private var store

    var body: some View {
        let templates = (try? store.templates()) ?? []

        ScrollView {
            if templates.isEmpty {
                EmptyState(
                    "No templates yet",
                    systemImage: "books.vertical",
                    message: "Save a workout plan once and start from it any time.",
                    actionTitle: "Create template",
                    action: onCreateTemplate
                )
            } else {
                GroupedSection {
                    ForEach(templates) { template in
                        ListRow(template.title)
                    }
                }
                .padding(Spacing.lg)
            }
        }
        .defaultScrollAnchor(templates.isEmpty ? .center : .top, for: .alignment)
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .accessibilityIdentifier("gym-library")
    }
}

#Preview(traits: .sampleData) {
    GymLibraryView {}
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
}
