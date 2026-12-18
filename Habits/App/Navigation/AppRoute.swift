import SwiftUI

/// Every screen the root `NavigationStack` can push, as data.
///
/// Typed routes let deep links (I5d) and state restoration build a path without touching views.
enum AppRoute: Hashable {
    /// A space's root view, pushed from its home card.
    case space(SpaceID)
    /// One Gym session, by its stable `Session.uuid`. Reached from `habits://gym/session/<id>`.
    case gymSession(UUID)

    /// The space this route belongs to, which decides its theme.
    var spaceID: SpaceID {
        switch self {
        case .space(let id): id
        case .gymSession: .gym
        }
    }
}

extension EnvironmentValues {
    /// The active space's colors. The app default outside any space; each pushed space
    /// route injects its own, so leaving a space restores the default automatically.
    @Entry var spaceTheme: SpaceTheme = .appDefault

    /// Pushes a route onto the root navigation stack. Set by `RootView`; does nothing in previews.
    @Entry var openRoute = OpenRouteAction()
}

/// Pushes a route from anywhere in the app: `openRoute(.gymSession(id))`.
struct OpenRouteAction {
    var path: Binding<[AppRoute]>?

    func callAsFunction(_ route: AppRoute) {
        path?.wrappedValue.append(route)
    }
}

extension View {
    /// Applies a space theme to the environment and the system tint.
    func spaceTheme(_ theme: SpaceTheme) -> some View {
        environment(\.spaceTheme, theme)
            .tint(theme.primary)
    }
}

extension SpaceRegistry {
    /// The theme a route should show: its space's theme, or the app default when there is no route.
    func theme(for route: AppRoute?) -> SpaceTheme {
        guard let route, let space = space(route.spaceID) else { return .appDefault }
        return space.theme
    }

    /// The view for a route. Unknown or unavailable spaces show nothing.
    @ViewBuilder
    func destination(for route: AppRoute) -> some View {
        switch route {
        case .space(let id):
            if let space = space(id), space.isAvailable {
                space.rootView()
                    .spaceTheme(space.theme)
            }
        case .gymSession(let id):
            GymSessionView(sessionID: id)
                .spaceTheme(theme(for: route))
        }
    }
}
