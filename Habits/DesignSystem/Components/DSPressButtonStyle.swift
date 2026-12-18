import SwiftUI

/// The pressed and disabled feedback shared by every design-system button.
///
/// Pressed buttons shrink slightly and dim, animated with `Motion.quick`. Under Reduce Motion
/// they only dim. Disabled buttons fade to `Color.ds.disabledOpacity`.
struct DSPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(Self.scale(isPressed: configuration.isPressed, reduceMotion: reduceMotion))
            .opacity(Self.opacity(isPressed: configuration.isPressed, isEnabled: isEnabled))
            .animation(Motion.quick.animation(reduceMotion: reduceMotion), value: configuration.isPressed)
    }

    /// The scale for a button: `Motion.pressedScale` while pressed, unless Reduce Motion is on.
    static func scale(isPressed: Bool, reduceMotion: Bool) -> CGFloat {
        isPressed && !reduceMotion ? Motion.pressedScale : 1
    }

    /// The opacity for a button: disabled wins over pressed.
    static func opacity(isPressed: Bool, isEnabled: Bool) -> Double {
        if !isEnabled { return Color.ds.disabledOpacity }
        return isPressed ? Motion.pressedOpacity : 1
    }
}
