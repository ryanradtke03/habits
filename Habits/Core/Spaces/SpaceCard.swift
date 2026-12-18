import SwiftUI

/// The standard home-screen card for a space: icon, name and a one-line subtitle.
///
/// Uses system styles until the design tokens and glass modifiers land in M0.
struct SpaceCard: View {
    let name: String
    let icon: String
    let subtitle: String
    let theme: SpaceTheme

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(theme.primary)
                .frame(width: 44, height: 44)
                .background(theme.primary.opacity(0.15), in: .rect(cornerRadius: 12))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
        .background(.regularMaterial, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack {
        SpaceCard(name: "Gym", icon: "dumbbell.fill", subtitle: "Workouts and history", theme: .gym)
        SpaceCard(name: "Food", icon: "fork.knife", subtitle: "Coming soon", theme: .food)
    }
    .padding()
    .preferredColorScheme(.dark)
}
