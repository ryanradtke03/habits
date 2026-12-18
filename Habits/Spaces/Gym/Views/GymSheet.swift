import SwiftUI

/// The sheets the Workouts home screen can open.
enum GymSheet: String, Identifiable {
    /// Pick a template to start from, or create one.
    case newWorkout
    /// The template editor. A placeholder until M5.
    case createTemplate

    var id: Self { self }
}

/// Stands in for the template editor (M5).
struct CreateTemplatePlaceholderSheet: View {
    var body: some View {
        SheetScaffold("Create template") {
            ScrollView {
                EmptyState(
                    "Coming soon",
                    systemImage: "square.and.pencil",
                    message: "Building your own templates is coming soon."
                )
            }
            .defaultScrollAnchor(.center, for: .alignment)
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    CreateTemplatePlaceholderSheet()
        .preferredColorScheme(.dark)
}
