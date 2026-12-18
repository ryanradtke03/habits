import SwiftUI

/// The Gym space's first screen. Placeholder until the Workouts home lands in M1.
struct GymRootView: View {
    var body: some View {
        ContentUnavailableView(
            "Workouts",
            systemImage: "dumbbell.fill",
            description: Text("The Workouts home screen arrives in M1.")
        )
        .navigationTitle("Gym")
    }
}

#Preview(traits: .sampleData) {
    NavigationStack {
        GymRootView()
    }
}
