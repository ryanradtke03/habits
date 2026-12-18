import SwiftUI

extension View {
    /// Covers a tab with its search results while there is something to search for.
    ///
    /// The tab stays underneath, untouched, so it is exactly where it was when the search ends.
    func searchResults<Results: View>(
        for search: GymSearch?,
        @ViewBuilder results: (GymSearch) -> Results
    ) -> some View {
        accessibilityHidden(search != nil)
            .overlay {
                if let search {
                    results(search)
                        .scrollDismissesKeyboard(.immediately)
                        .background(Color.ds.bg)
                }
            }
    }
}

extension EnvironmentValues {
    /// True while the Gym search bar is open, even before anything is typed.
    @Entry var isSearchingGym = false
}

extension View {
    /// For a tab's main list. The title is small during a search; if the list was at the top, this
    /// scrolls it back there afterwards, so the large title returns too.
    func returnsToTopAfterSearch() -> some View {
        modifier(ReturnToTopAfterSearch())
    }
}

private struct ReturnToTopAfterSearch: ViewModifier {
    @Environment(\.isSearchingGym) private var isSearching
    @State private var position = ScrollPosition()
    @State private var isAtTop = true
    @State private var wasAtTop = true

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top <= 1
            } action: { _, isAtTop in
                self.isAtTop = isAtTop
            }
            .onChange(of: isSearching) {
                if isSearching {
                    wasAtTop = isAtTop
                } else if wasAtTop {
                    position.scrollTo(edge: .top)
                }
            }
    }
}

/// What a search that finds nothing shows.
struct NoSearchResults: View {
    let search: GymSearch

    var body: some View {
        ScrollView {
            EmptyState(
                "No results for ‘\(search.text)’",
                systemImage: "magnifyingglass",
                message: "Try a workout title or an exercise."
            )
        }
    }
}

#Preview {
    if let search = GymSearch("zumba") {
        NoSearchResults(search: search)
            .background(Color.ds.bg)
            .preferredColorScheme(.dark)
    }
}
