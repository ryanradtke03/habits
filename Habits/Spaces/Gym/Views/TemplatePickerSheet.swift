import SwiftUI

/// The sheet the + button opens: create a template, or tap a saved one to start working out.
struct TemplatePickerSheet: View {
    let onCreateTemplate: () -> Void
    let onPick: (WorkoutTemplate) -> Void

    @Environment(GymStore.self) private var store

    var body: some View {
        let templates = (try? store.templates()) ?? []

        SheetScaffold("New workout") {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    GroupedSection(
                        footer: templates.isEmpty ? "Save a workout plan once and start from it any time." : nil
                    ) {
                        ListRow("Create new template", icon: "plus", action: onCreateTemplate)
                    }
                    if !templates.isEmpty {
                        GroupedSection("Start from a template") {
                            ForEach(templates) { template in
                                ListRow(template.title, subtitle: TemplateSummary.subtitle(for: template)) {
                                    onPick(template)
                                }
                            }
                        }
                    }
                }
                .padding(Spacing.lg)
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview(traits: .sampleData) {
    TemplatePickerSheet(onCreateTemplate: {}, onPick: { _ in })
        .spaceTheme(.gym)
        .preferredColorScheme(.dark)
}
