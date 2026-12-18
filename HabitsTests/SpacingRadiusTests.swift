import CoreGraphics
import Testing

@testable import Habits

@MainActor
struct SpacingRadiusTests {
    @Test func spacingMatchesThePlan() {
        #expect(Spacing.all.map(\.value) == [4, 8, 12, 16, 20, 28])
        #expect(Spacing.minTapTarget == 44)
    }

    @Test func radiiMatchThePlan() {
        #expect(Radius.section == 26)
        #expect(Radius.control == 12)
    }

    @Test func concentricRadiusSubtractsPadding() {
        #expect(Radius.concentric(in: Radius.section, padding: Spacing.lg) == 10)
        #expect(Radius.concentric(in: Radius.control, padding: Spacing.xs) == 8)
    }

    @Test func concentricRadiusNeverGoesNegative() {
        #expect(Radius.concentric(in: Radius.control, padding: Spacing.section) == 0)
    }
}
