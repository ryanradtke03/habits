import SwiftUI

/// An icon-only Liquid Glass button for the navigation layer: top bar close and more buttons,
/// floating actions. At least 44 × 44 pt; the icon grows with Dynamic Type.
struct GlassIconButton: View {
    private let systemImage: String
    private let accessibilityLabel: LocalizedStringKey
    private let action: () -> Void

    /// - Parameters:
    ///   - systemImage: The SF Symbol to show.
    ///   - accessibilityLabel: What VoiceOver reads. Required, since the button has no text.
    ///   - action: Runs on tap.
    init(_ systemImage: String, accessibilityLabel: LocalizedStringKey, action: @escaping () -> Void) {
        self.systemImage = systemImage
        self.accessibilityLabel = accessibilityLabel
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(Font.ds.headline)
                .foregroundStyle(Color.ds.text)
                .padding(Spacing.sm)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .contentShape(Radius.pill)
                .dsGlass()
        }
        .buttonStyle(DSPressButtonStyle())
        .accessibilityLabel(Text(accessibilityLabel))
    }
}

#Preview {
    VStack(spacing: Spacing.section) {
        HStack(spacing: Spacing.lg) {
            GlassIconButton("xmark", accessibilityLabel: "Close") {}
            GlassIconButton("ellipsis", accessibilityLabel: "More") {}
            GlassIconButton("plus", accessibilityLabel: "Add") {}.disabled(true)
        }
        GlassIconButton("xmark", accessibilityLabel: "Close") {}
            .dynamicTypeSize(.accessibility5)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(LinearGradient(colors: [.blue, .orange], startPoint: .top, endPoint: .bottom))
    .preferredColorScheme(.dark)
}
