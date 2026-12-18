import SwiftUI

/// A space's colors: an accent pair that shared components read from the environment.
///
/// Neutrals (background, surface, text) are shared by every space and come from the design
/// system (task 0.1). Hex values may appear only here and in `Palette.swift`.
struct SpaceTheme: Equatable {
    /// Main actions, logged sets, selected tab.
    let primary: Color
    /// In progress, live timer.
    let accent: Color

    /// Used outside any space, such as on the app home screen.
    static let appDefault = SpaceTheme(primary: Color(hex: 0x00E5FF), accent: Color(hex: 0xFF9E2C))

    /// Gym: cyan and orange.
    static let gym = SpaceTheme(primary: Color(hex: 0x00E5FF), accent: Color(hex: 0xFF9E2C))

    /// Placeholder until the Food palette is decided (Q2).
    static let food = SpaceTheme(primary: Color(hex: 0x8A939C), accent: Color(hex: 0x5E666E))

    /// Placeholder until the Daily palette is decided (Q2).
    static let daily = SpaceTheme(primary: Color(hex: 0x8A939C), accent: Color(hex: 0x5E666E))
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
