import SwiftUI
import Testing

@testable import Habits

@MainActor
struct ButtonTests {

    @Test func pillPrimaryRoleUsesPrimaryColors() {
        #expect(PillButton.Role.primary.fill.color(in: .gym) == Color.ds.primaryFill.color(in: .gym))
        #expect(PillButton.Role.primary.foreground.color(in: .gym) == SpaceTheme.gym.primary)
    }

    @Test func pillAccentRoleUsesAccentColors() {
        #expect(PillButton.Role.accent.fill.color(in: .gym) == Color.ds.accentFill.color(in: .gym))
        #expect(PillButton.Role.accent.foreground.color(in: .gym) == SpaceTheme.gym.accent)
    }

    @Test func pressedButtonsShrinkUnlessReduceMotion() {
        #expect(DSPressButtonStyle.scale(isPressed: false, reduceMotion: false) == 1)
        #expect(DSPressButtonStyle.scale(isPressed: true, reduceMotion: false) == Motion.pressedScale)
        #expect(DSPressButtonStyle.scale(isPressed: true, reduceMotion: true) == 1)
    }

    @Test func opacityReflectsPressedAndDisabled() {
        #expect(DSPressButtonStyle.opacity(isPressed: false, isEnabled: true) == 1)
        #expect(DSPressButtonStyle.opacity(isPressed: true, isEnabled: true) == Motion.pressedOpacity)
        #expect(DSPressButtonStyle.opacity(isPressed: false, isEnabled: false) == Color.ds.disabledOpacity)
        #expect(DSPressButtonStyle.opacity(isPressed: true, isEnabled: false) == Color.ds.disabledOpacity)
    }
}
