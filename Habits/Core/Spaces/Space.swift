import SwiftUI

/// Identifies a space. New spaces add a case here and register in `SpaceRegistry`.
enum SpaceID: String, CaseIterable, Hashable {
    case gym
    case food
    case daily
}

/// The plug-in point every space module implements: Gym now, Food and Daily later.
///
/// A space supplies its identity, theme, a card for the app home screen, and the root view
/// pushed when the card is tapped.
protocol Space {
    associatedtype HomeCard: View
    associatedtype Root: View

    var id: SpaceID { get }
    var name: String { get }
    /// An SF Symbol name.
    var icon: String { get }
    var theme: SpaceTheme { get }
    /// False shows the space as "coming soon": dimmed and not tappable.
    var isAvailable: Bool { get }

    @ViewBuilder func homeCard() -> HomeCard
    @ViewBuilder func rootView() -> Root
}

/// A type-erased `Space`, so the registry can hold different spaces in one list.
struct AnySpace: Identifiable {
    let id: SpaceID
    let name: String
    let icon: String
    let theme: SpaceTheme
    let isAvailable: Bool
    private let makeHomeCard: () -> AnyView
    private let makeRootView: () -> AnyView

    init<S: Space>(_ space: S) {
        id = space.id
        name = space.name
        icon = space.icon
        theme = space.theme
        isAvailable = space.isAvailable
        makeHomeCard = { AnyView(space.homeCard()) }
        makeRootView = { AnyView(space.rootView()) }
    }

    func homeCard() -> AnyView { makeHomeCard() }
    func rootView() -> AnyView { makeRootView() }
}

/// A space that is listed on the home screen but not built yet.
struct ComingSoonSpace: Space {
    let id: SpaceID
    let name: String
    let icon: String
    let theme: SpaceTheme
    let tagline: String
    var isAvailable: Bool { false }

    func homeCard() -> some View {
        SpaceCard(name: name, icon: icon, subtitle: "\(tagline) · Coming soon", theme: theme)
    }

    func rootView() -> some View {
        EmptyView()
    }
}
