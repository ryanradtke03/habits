import SwiftUI

/// The Gym space's first screen. Placeholder until the Workouts home lands in M1.
struct GymRootView: View {
    @Environment(\.spaceTheme) private var theme

    var body: some View {
        ContentUnavailableView {
            Label("Workouts", systemImage: "dumbbell.fill")
                .foregroundStyle(theme.primary)
        } description: {
            Text("The Workouts home screen arrives in M1.")
        }
        .navigationTitle("Gym")
    }
}

#Preview(traits: .sampleData) {
    NavigationStack {
        GymRootView()
            .spaceTheme(.gym)
    }
    .preferredColorScheme(.dark)
}
