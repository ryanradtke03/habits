import SwiftUI

/// The Library tab: workout templates, most recently used first.
struct GymLibraryView: View {
    @Environment(GymStore.self) private var store

    var body: some View {
        let templates = (try? store.templates()) ?? []

        ScrollView {
            if templates.isEmpty {
                EmptyState(
                    "No templates yet",
                    systemImage: "books.vertical",
                    message: "Workout templates show up here."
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
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .accessibilityIdentifier("gym-library")
    }
}

#Preview(traits: .sampleData) {
    GymLibraryView()
        .background(Color.ds.bg)
        .preferredColorScheme(.dark)
}
