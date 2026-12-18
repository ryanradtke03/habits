import SwiftUI

/// What a screen shows when it has nothing yet: an SF Symbol, a title, a short message and an
/// optional action.
struct EmptyState: View {
    let title: String
    let systemImage: String
    let message: String
    let actionTitle: String?
    let action: (() -> Void)?

    init(
        _ title: String,
        systemImage: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.systemImage = systemImage
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    /// The button shows only when both a title and an action are given.
    var showsAction: Bool {
        actionTitle != nil && action != nil
    }

    var body: some View {
        VStack(spacing: Spacing.lg) {
            VStack(spacing: Spacing.sm) {
                Image(systemName: systemImage)
                    .font(Font.ds.largeTitle)
                    .foregroundStyle(Color.ds.textSecondary)
                    .padding(.bottom, Spacing.xs)
                    .accessibilityHidden(true)
                Text(title)
                    .font(Font.ds.title)
                    .foregroundStyle(Color.ds.text)
                Text(message)
                    .font(Font.ds.body)
                    .foregroundStyle(Color.ds.textSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)

            if showsAction, let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(Font.ds.headline)
                        .foregroundStyle(Color.ds.primary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Spacing.xl)
                        .padding(.vertical, Spacing.sm)
                        .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                        .background(Color.ds.primaryFill, in: Radius.pill)
                        .contentShape(Radius.pill)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    EmptyState(
        "No workouts yet",
        systemImage: "dumbbell",
        message: "Start a workout and it will show up here.",
        actionTitle: "Start Workout"
    ) {}
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}

#Preview("Accessibility 5") {
    ScrollView {
        EmptyState("No history", systemImage: "clock", message: "Finished workouts appear here.")
    }
    .background(Color.ds.bg)
    .dynamicTypeSize(.accessibility5)
    .preferredColorScheme(.dark)
}
