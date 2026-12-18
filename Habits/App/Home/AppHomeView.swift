import SwiftUI

/// The app's landing screen: one card per space from the registry.
///
/// Available spaces are buttons; coming-soon spaces are dimmed and not tappable.
struct AppHomeView: View {
    var registry = SpaceRegistry.standard
    /// Called with the space the user tapped. Routing is wired up by the caller.
    var onOpen: (SpaceID) -> Void = { _ in }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(registry.spaces) { space in
                    SpaceCardButton(space: space) { onOpen(space.id) }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .navigationTitle("Habits")
    }
}

/// A space's home card as a button, dimmed and disabled when the space is coming soon.
private struct SpaceCardButton: View {
    let space: AnySpace
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            space.homeCard()
                .contentShape(.rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .disabled(!space.isAvailable)
        .opacity(space.isAvailable ? 1 : 0.55)
        .accessibilityLabel(space.name)
        .accessibilityHint(space.isAvailable ? "Opens \(space.name)" : "Coming soon")
        .accessibilityIdentifier("space-\(space.id.rawValue)")
    }
}

#Preview(traits: .sampleData) {
    NavigationStack {
        AppHomeView()
    }
    .preferredColorScheme(.dark)
}
