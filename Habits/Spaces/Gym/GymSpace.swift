import SwiftUI

/// The Gym space: workout templates, fast set logging and history.
struct GymSpace: Space {
    let id = SpaceID.gym
    let name = "Gym"
    let icon = "dumbbell.fill"
    let theme = SpaceTheme.gym
    let isAvailable = true

    func homeCard() -> some View {
        SpaceCard(name: name, icon: icon, subtitle: "Workouts and history", theme: theme)
    }

    func rootView() -> some View {
        GymRootView()
    }
}
