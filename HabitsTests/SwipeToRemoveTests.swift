import CoreGraphics
import Testing

@testable import Habits

@MainActor
struct SwipeToRemoveTests {
    private let button = SwipeToRemoveSpec.buttonWidth

    @Test func theRowFollowsTheFingerButNeverGoesRight() {
        #expect(SwipeToRemoveSpec.offset(isOpen: false, translation: -30) == -30)
        #expect(SwipeToRemoveSpec.offset(isOpen: false, translation: 30) == 0)
        #expect(SwipeToRemoveSpec.offset(isOpen: true, translation: 0) == -button)
        #expect(SwipeToRemoveSpec.offset(isOpen: true, translation: 500) == 0)
    }

    @Test func aShortSwipeOpensAndALongOneRemoves() {
        func outcome(_ offset: CGFloat, velocity: CGFloat = 0) -> SwipeToRemoveSpec.Outcome {
            SwipeToRemoveSpec.outcome(offset: offset, velocity: velocity, rowWidth: 360)
        }
        #expect(outcome(-20) == .close)
        #expect(outcome(-60) == .open)
        #expect(outcome(-170) == .open)
        #expect(outcome(-190) == .remove)
        // A flick opens it early or closes it, but never removes by itself.
        #expect(outcome(-20, velocity: -2000) == .open)
        #expect(outcome(-60, velocity: 800) == .close)
    }
}
