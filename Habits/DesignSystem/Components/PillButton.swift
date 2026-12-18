import SwiftUI

/// A secondary action in the content layer ("Add Set", "Resume"): a solid capsule, never
/// glass. At least 44 pt tall; the title wraps at large Dynamic Type sizes.
struct PillButton: View {
    /// Which space color the button uses.
    enum Role: CaseIterable, Sendable {
        /// `primaryFill` background, `primary` label. Most secondary actions, like Add Set.
        case primary
        /// `accentFill` background, `accent` label. Resuming something in progress.
        case accent

        /// The capsule's background.
        var fill: SpaceColor {
            switch self {
            case .primary: Color.ds.primaryFill
            case .accent: Color.ds.accentFill
            }
        }

        /// The title and icon color.
        var foreground: SpaceColor {
            switch self {
            case .primary: Color.ds.primary
            case .accent: Color.ds.accent
            }
        }
    }

    private let title: LocalizedStringKey
    private let systemImage: String?
    private let role: Role
    private let action: () -> Void

    /// A pill with a title, an optional leading SF Symbol and a color role.
    init(
        _ title: LocalizedStringKey,
        systemImage: String? = nil,
        role: Role = .primary,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.role = role
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            label
                .font(Font.ds.headline)
                .foregroundStyle(role.foreground)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.sm)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .background(role.fill, in: Radius.pill)
                .contentShape(Radius.pill)
        }
        .buttonStyle(DSPressButtonStyle())
    }

    @ViewBuilder private var label: some View {
        if let systemImage {
            // Not a `Label`: inside a `List` it reserves an icon column and pushes the title away.
            HStack(spacing: Spacing.sm) {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
                Text(title)
            }
        } else {
            Text(title)
        }
    }
}

#Preview {
    VStack(spacing: Spacing.lg) {
        PillButton("Add Set", systemImage: "plus") {}
        PillButton("Resume", systemImage: "play.fill", role: .accent) {}
        PillButton("Add Set") {}
        PillButton("Add Set", systemImage: "plus") {}.disabled(true)
        PillButton("Add Set", systemImage: "plus") {}
            .dynamicTypeSize(.accessibility5)
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
