import SwiftUI

/// A space's colors: a primary and accent pair that `Color.ds.primary` and `Color.ds.accent`
/// read from the environment.
///
/// Neutrals (background, surface, text) are shared by every space and live in `Palette.swift`.
/// Hex values may appear only here and in `Palette.swift`.
struct SpaceTheme: Equatable, Sendable {
    /// Main actions, logged sets, selected tab.
    let primary: Color
    /// In progress, live timer.
    let accent: Color

    /// Used outside any space, such as on the app home screen.
    static let appDefault = gym

    /// Gym: cyan #00E5FF and orange #FF9E2C, from the asset catalog.
    static let gym = SpaceTheme(primary: Color(.gymPrimary), accent: Color(.gymAccent))

    /// Placeholder until the Food palette is decided (Q2).
    static let food = SpaceTheme(primary: Color(hex: 0x8A939C), accent: Color(hex: 0x5E666E))

    /// Placeholder until the Daily palette is decided (Q2).
    static let daily = SpaceTheme(primary: Color(hex: 0x8A939C), accent: Color(hex: 0x5E666E))
}

extension EnvironmentValues {
    /// The active space's colors. The app default outside any space; each pushed space
    /// route injects its own, so leaving a space restores the default automatically.
    @Entry var spaceTheme: SpaceTheme = .appDefault
}

extension Color {
    /// A color from a 24-bit RGB hex value, e.g. `0x00E5FF`. Only for theme and palette files.
    fileprivate init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
