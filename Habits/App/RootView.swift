import SwiftData
import SwiftUI

/// The app's root: a navigation stack driven by typed `AppRoute`s, with AppHome at the bottom.
struct RootView: View {
    var registry = SpaceRegistry.standard
    @State private var path: [AppRoute] = []
    @Namespace private var zoomNamespace

    #if DEBUG
        @State private var showingDebugMenu = false
    #endif

    var body: some View {
        NavigationStack(path: $path) {
            AppHomeView(registry: registry) { id in
                path.append(.space(id))
            }
            .navigationDestination(for: AppRoute.self) { route in
                registry.destination(for: route)
                    .zoomTransition(from: route)
            }
            #if DEBUG
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Debug menu", systemImage: "ladybug") {
                            showingDebugMenu = true
                        }
                    }
                }
                .sheet(isPresented: $showingDebugMenu) {
                    DebugMenuView()
                }
            #endif
        }
        .environment(\.zoomNamespace, zoomNamespace)
        .abandonedWorkoutPrompt(path: $path)
        .environment(\.openRoute, OpenRouteAction(path: $path))
        .spaceTheme(.appDefault)
        .preferredColorScheme(.dark)
        .onOpenURL { url in
            // Unknown links are ignored, so a bad URL never strands the user on a broken screen.
            if let linkPath = DeepLink.path(for: url) {
                path = linkPath
            }
        }
    }
}

#Preview(traits: .sampleData) {
    RootView()
}
