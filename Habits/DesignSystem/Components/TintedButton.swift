import SwiftUI

/// The one main action on a screen (Finish, +): a capsule of glass tinted with the space's
/// primary color. At least 44 pt tall; the title wraps at large Dynamic Type sizes.
///
/// Under Reduce Transparency the glass becomes solid `primary`, so the label switches to a
/// dark color to stay readable.
struct TintedButton: View {
    private enum Content {
        case title(LocalizedStringKey, systemImage: String?)
        case icon(String, accessibilityLabel: LocalizedStringKey)
    }

    private let content: Content
    private let action: () -> Void

    /// A button with a title and an optional leading SF Symbol.
    init(_ title: LocalizedStringKey, systemImage: String? = nil, action: @escaping () -> Void) {
        content = .title(title, systemImage: systemImage)
        self.action = action
    }

    /// An icon-only button. `accessibilityLabel` is what VoiceOver reads.
    init(systemImage: String, accessibilityLabel: LocalizedStringKey, action: @escaping () -> Void) {
        content = .icon(systemImage, accessibilityLabel: accessibilityLabel)
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            label
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.bg)  // dark on bright primary, glass or solid
                .multilineTextAlignment(.center)
                .padding(.horizontal, horizontalPadding)
                .padding(.vertical, Spacing.sm)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .contentShape(Radius.pill)
                .dsGlassTinted()
        }
        .buttonStyle(DSPressButtonStyle())
    }

    @ViewBuilder private var label: some View {
        switch content {
        case .title(let title, let systemImage?):
            Label(title, systemImage: systemImage)
        case .title(let title, nil):
            Text(title)
        case .icon(let systemImage, let accessibilityLabel):
            Image(systemName: systemImage)
                .accessibilityLabel(Text(accessibilityLabel))
        }
    }

    private var horizontalPadding: CGFloat {
        if case .icon = content { return Spacing.sm }
        return Spacing.xl
    }
}

#Preview {
    VStack(spacing: Spacing.lg) {
        TintedButton("Finish", systemImage: "checkmark") {}
        TintedButton("Finish") {}
        TintedButton(systemImage: "plus", accessibilityLabel: "Add") {}
        TintedButton("Finish") {}.disabled(true)
        TintedButton("Finish workout", systemImage: "checkmark") {}
            .dynamicTypeSize(.accessibility5)
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(LinearGradient(colors: [.blue, .orange], startPoint: .top, endPoint: .bottom))
    .preferredColorScheme(.dark)
}
