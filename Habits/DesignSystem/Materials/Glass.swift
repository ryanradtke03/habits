import SwiftUI

/// Liquid Glass for the navigation layer only: top bar buttons, the tab bar and floating
/// actions. Content uses `Color.ds.fill` tokens, never glass.
///
/// With Reduce Transparency on, glass becomes a solid shape: `surface` for plain glass and the
/// space's `primary` for tinted glass.
extension View {
    /// Plain Liquid Glass in a capsule.
    func dsGlass(interactive: Bool = true) -> some View {
        dsGlass(in: Radius.pill, interactive: interactive)
    }

    /// Plain Liquid Glass in `shape`.
    func dsGlass(in shape: some Shape, interactive: Bool = true) -> some View {
        modifier(DSGlassModifier(shape: shape, tinted: false, interactive: interactive))
    }

    /// Glass tinted with the space's primary color, for the one main action per screen
    /// (Finish, +). In a capsule.
    func dsGlassTinted(interactive: Bool = true) -> some View {
        dsGlassTinted(in: Radius.pill, interactive: interactive)
    }

    /// Glass tinted with the space's primary color, in `shape`.
    func dsGlassTinted(in shape: some Shape, interactive: Bool = true) -> some View {
        modifier(DSGlassModifier(shape: shape, tinted: true, interactive: interactive))
    }
}

/// The solid color glass falls back to when Reduce Transparency is on.
enum GlassFallback {
    static func color(tinted: Bool, theme: SpaceTheme) -> Color {
        tinted ? theme.primary : Color.ds.surface
    }
}

private struct DSGlassModifier<S: Shape>: ViewModifier {
    let shape: S
    let tinted: Bool
    let interactive: Bool

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.spaceTheme) private var theme

    func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(GlassFallback.color(tinted: tinted, theme: theme), in: shape)
        } else {
            content.glassEffect(glass, in: shape)
        }
    }

    private var glass: Glass {
        let base: Glass = tinted ? .regular.tint(theme.primary) : .regular
        return interactive ? base.interactive() : base
    }
}

#Preview {
    VStack(spacing: Spacing.lg) {
        Image(systemName: "xmark")
            .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
            .dsGlass()
        Text("Finish")
            .font(Font.ds.headline)
            .padding(.horizontal, Spacing.xl)
            .frame(minHeight: Spacing.minTapTarget)
            .dsGlassTinted()
    }
    .foregroundStyle(Color.ds.text)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(LinearGradient(colors: [.blue, .orange], startPoint: .top, endPoint: .bottom))
    .preferredColorScheme(.dark)
}
