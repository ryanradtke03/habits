import SwiftUI
import Testing

@testable import Habits

@MainActor
struct MotionHapticsTests {
    @Test func motionPresetsMatchThePlan() {
        #expect(Motion.standard.animation == .smooth)
        #expect(Motion.quick.animation == .snappy)
        #expect(Motion.bounce.animation == .bouncy)
    }

    @Test(arguments: Motion.allCases)
    func reduceMotionSwapsSpringsForAFade(motion: Motion) {
        #expect(motion.animation(reduceMotion: true) == Motion.reducedFade)
        #expect(motion.animation(reduceMotion: false) == motion.animation)
    }

    @Test func hapticPresetsMatchThePlan() {
        #expect(Haptic.setLogged.feedback == .impact(weight: .light))
        #expect(Haptic.finish.feedback == .success)
        #expect(Haptic.warning.feedback == .warning)
    }

    @Test func numbersRollUnlessReduceMotionIsOn() {
        #expect(Motion.rollingNumber(reduceMotion: false) == .numericText())
        #expect(Motion.rollingNumber(reduceMotion: true) == .opacity)
    }
}
