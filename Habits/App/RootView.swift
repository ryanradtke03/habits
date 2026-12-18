import SwiftData
import SwiftUI

/// The app's root: a navigation stack driven by typed `AppRoute`s, with AppHome at the bottom.
struct RootView: View {
    var registry = SpaceRegistry.standard
    @State private var path: [AppRoute] = []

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
        .spaceTheme(.appDefault)
        .preferredColorScheme(.dark)
    }
}

#Preview(traits: .sampleData) {
    RootView()
}
