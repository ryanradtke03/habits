import SwiftUI

/// The app's landing screen: one card per space from the registry.
///
/// Available spaces are buttons; coming-soon spaces are dimmed and not tappable.
struct AppHomeView: View {
    var registry = SpaceRegistry.standard
    /// Called with the space the user tapped. Routing is wired up by the caller.
    var onOpen: (SpaceID) -> Void = { _ in }

    @State private var showingSettings = false

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.md) {
                ForEach(registry.spaces) { space in
                    SpaceCardButton(space: space) { onOpen(space.id) }
                }
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.top, Spacing.sm)
        }
        .navigationTitle("Habits")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Settings", systemImage: "gearshape") { showingSettings = true }
                    .accessibilityIdentifier("settings-button")
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
    }
}

/// A space's home card as a button, dimmed and disabled when the space is coming soon.
private struct SpaceCardButton: View {
    let space: AnySpace
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            space.homeCard()
                .contentShape(.rect(cornerRadius: Radius.section))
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
