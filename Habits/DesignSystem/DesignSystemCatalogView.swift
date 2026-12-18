#if DEBUG
    import SwiftUI

    /// Every design token and shared component on one screen, for checking them on device.
    /// Debug builds only. Filled in by task 0.7 as the tokens and components land.
    struct DesignSystemCatalogView: View {
        var body: some View {
            ContentUnavailableView(
                "Design catalog",
                systemImage: "paintpalette",
                description: Text("Tokens and components appear here once M0 lands.")
            )
            .navigationTitle("Design catalog")
        }
    }

    #Preview {
        NavigationStack {
            DesignSystemCatalogView()
        }
    }
#endif
