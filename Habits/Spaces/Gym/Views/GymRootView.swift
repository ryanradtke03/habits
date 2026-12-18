import SwiftUI

/// The Gym space's first screen: History and Library, switched by a floating tab bar.
struct GymRootView: View {
    @AppStorage(GymTab.storageKey) private var selection = GymTab.initial

    var body: some View {
        // The system `TabView` keeps each tab's scroll position and works with the large title
        // (two scroll views in a `ZStack` hide it). Its own bar is replaced by `GymTabBar`.
        TabView(selection: $selection) {
            ForEach(GymTab.allCases) { tab in
                Tab(value: tab) {
                    content(for: tab)
                        .background(Color.ds.bg)
                        .toolbarVisibility(.hidden, for: .tabBar)
                }
            }
        }
        .safeAreaBar(edge: .bottom) {
            GymTabBar(selection: $selection)
                .padding(.bottom, Spacing.sm)
        }
        .navigationTitle("Gym")
    }

    @ViewBuilder
    private func content(for tab: GymTab) -> some View {
        switch tab {
        case .history: GymHistoryView()
        case .library: GymLibraryView()
        }
    }
}

#Preview(traits: .sampleData) {
    NavigationStack {
        GymRootView()
            .spaceTheme(.gym)
    }
    .preferredColorScheme(.dark)
}
