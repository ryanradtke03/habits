import Foundation

/// Every space the app knows about, in home-screen order.
struct SpaceRegistry {
    let spaces: [AnySpace]

    /// Gym is available; Food and Daily are listed as coming soon.
    static let standard = SpaceRegistry(spaces: [
        AnySpace(GymSpace()),
        AnySpace(
            ComingSoonSpace(
                id: .food,
                name: "Food",
                icon: "fork.knife",
                theme: .food,
                tagline: "Meal tracking"
            )
        ),
        AnySpace(
            ComingSoonSpace(
                id: .daily,
                name: "Daily",
                icon: "checklist",
                theme: .daily,
                tagline: "Pills, study and other daily habits"
            )
        ),
    ])

    func space(_ id: SpaceID) -> AnySpace? {
        spaces.first { $0.id == id }
    }
}
