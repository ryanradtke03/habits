import SwiftUI

/// The standard home-screen card for a space: icon, name and a one-line subtitle.
struct SpaceCard: View {
    let name: String
    let icon: String
    let subtitle: String
    let theme: SpaceTheme

    /// The icon tile sits `Spacing.lg` inside the card, so its corners follow the card's.
    private let iconRadius = Radius.concentric(in: Radius.section, padding: Spacing.lg)

    var body: some View {
        HStack(spacing: Spacing.lg) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(theme.primary)
                .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
                .background(Color.ds.primaryFill.color(in: theme), in: .rect(cornerRadius: iconRadius))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(name)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(Spacing.lg)
        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
        .background(.regularMaterial, in: .rect(cornerRadius: Radius.section))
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
