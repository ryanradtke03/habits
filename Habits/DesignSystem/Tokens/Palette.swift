import SwiftUI

/// Every color token, read as `Color.ds.name`.
///
/// Five base colors live in the asset catalog (`Assets.xcassets/Colors`); every other token
/// is derived from them here. Neutrals are shared by every space. `primary` and `accent`, and
/// the fills made from them, resolve from the active `SpaceTheme` in the environment, so the
/// same view shows each space's colors.
///
/// Hex values and `Color(red:green:blue:)` may appear only here and in `SpaceTheme.swift`.
struct DesignColors: Sendable {
    // MARK: Neutrals

    /// Screen background.
    let bg = Color(.baseBackground)
    /// Solid panels when glass is off.
    let surface = Color(.baseSurface)
    /// Primary text and icons.
    let text = Color(.baseText)
    /// Subtitles, captions, section headers.
    let textSecondary = Color(.baseText).opacity(0.6)
    /// Row dividers.
    let separator = Color(.baseText).opacity(0.12)
    /// Grouped section background.
    let fill = Color(.baseText).opacity(0.06)
    /// Steppers, inputs.
    let fillStrong = Color(.baseText).opacity(0.10)

    /// Delete buttons. The system red, which adapts to Increase Contrast.
    let destructive = Color.red
    /// Behind a row that needs fixing.
    let destructiveFill = Color.red.opacity(0.14)

    /// 0.4. Opacity applied to a disabled control.
    let disabledOpacity: Double = 0.4
    /// 0.6. Opacity of something optional that still works, like a spare option in a "Pick N" slot.
    let spareOpacity: Double = 0.6

    // MARK: Space colors

    /// Main actions, logged sets, selected tab.
    let primary = SpaceColor(role: .primary)
    /// In progress, live timer.
    let accent = SpaceColor(role: .accent)
    /// Secondary buttons like Add Set.
    let primaryFill = SpaceColor(role: .primary, opacity: 0.14)
    /// Resume button.
    let accentFill = SpaceColor(role: .accent, opacity: 0.18)
}

extension Color {
    /// The design system's color tokens.
    static let ds = DesignColors()
}

/// A color that resolves from the active `SpaceTheme` wherever it is drawn.
///
/// Use it anywhere a `ShapeStyle` is accepted (`foregroundStyle`, `background`, `fill`,
/// `tint`). Code that needs a concrete `Color` outside a view reads `SpaceTheme` directly.
struct SpaceColor: ShapeStyle, Sendable {
    enum Role: Sendable {
        case primary
        case accent
    }

    let role: Role
    var opacity: Double = 1

    func color(in theme: SpaceTheme) -> Color {
        let base =
            switch role {
            case .primary: theme.primary
            case .accent: theme.accent
            }
        return opacity == 1 ? base : base.opacity(opacity)
    }

    func resolve(in environment: EnvironmentValues) -> Color {
        color(in: environment.spaceTheme)
    }
}
