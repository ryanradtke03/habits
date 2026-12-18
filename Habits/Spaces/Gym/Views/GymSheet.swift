import SwiftUI

/// The sheets the Workouts home screen can open. Placeholders until their milestones land.
enum GymSheet: String, Identifiable {
    /// The template picker (M4).
    case newWorkout
    /// The template editor (M5).
    case createTemplate

    var id: Self { self }

    var title: String {
        switch self {
        case .newWorkout: "New workout"
        case .createTemplate: "Create template"
        }
    }

    var icon: String {
        switch self {
        case .newWorkout: "figure.strengthtraining.traditional"
        case .createTemplate: "square.and.pencil"
        }
    }

    var message: String {
        switch self {
        case .newWorkout: "Picking a template to start from is coming soon."
        case .createTemplate: "Building your own templates is coming soon."
        }
    }
}

/// What a `GymSheet` shows for now: its title, a line of text and Cancel.
struct GymPlaceholderSheet: View {
    let sheet: GymSheet

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                EmptyState("Coming soon", systemImage: sheet.icon, message: sheet.message)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .navigationTitle(sheet.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    GymPlaceholderSheet(sheet: .newWorkout)
        .preferredColorScheme(.dark)
}
