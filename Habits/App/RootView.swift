import SwiftData
import SwiftUI

/// The app's root: the navigation stack with AppHome at the bottom.
struct RootView: View {
    #if DEBUG
        @State private var showingDebugMenu = false
    #endif

    var body: some View {
        NavigationStack {
            AppHomeView()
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
        .preferredColorScheme(.dark)
    }
}

#Preview(traits: .sampleData) {
    RootView()
}
