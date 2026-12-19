import Foundation
import Testing

@testable import Habits

@MainActor
struct ValueStepperTests {
    private let enUS = Locale(identifier: "en_US")

    @Test func intStepsUpAndDown() {
        #expect(StepperMath.increment(8, by: 1, in: 0...999) == 9)
        #expect(StepperMath.decrement(8, by: 1, in: 0...999) == 7)
        #expect(StepperMath.increment(8, by: 5, in: 0...999) == 13)
    }

    @Test func doubleStepsUpAndDown() {
        #expect(StepperMath.increment(60.0, by: 2.5, in: 0...2000) == 62.5)
        #expect(StepperMath.decrement(62.5, by: 2.5, in: 0...2000) == 60.0)
    }

    @Test func intClampsAtBothEnds() {
        #expect(StepperMath.decrement(0, by: 1, in: 0...999) == 0)
        #expect(StepperMath.increment(999, by: 1, in: 0...999) == 999)
        #expect(StepperMath.increment(997, by: 5, in: 0...999) == 999)
        #expect(StepperMath.decrement(2, by: 5, in: 0...999) == 0)
    }

    @Test func doubleClampsAtBothEnds() {
        #expect(StepperMath.decrement(1.0, by: 2.5, in: 0...2000) == 0)
        #expect(StepperMath.increment(1999.0, by: 2.5, in: 0...2000) == 2000)
        #expect(StepperMath.decrement(0.0, by: 2.5, in: 0...2000) == 0)
    }

    @Test func outOfRangeValuesAreClampedIn() {
        #expect(StepperMath.increment(-10, by: 1, in: 0...999) == 0)
        #expect(StepperMath.decrement(5000.0, by: 2.5, in: 0...2000) == 2000)
    }

    @Test func typedNumbersMoveToTheNearestStep() {
        #expect(StepperMath.snap(46, to: 2.5, in: 0...1000) == 45)
        #expect(StepperMath.snap(46.5, to: 2.5, in: 0...1000) == 47.5)
        #expect(StepperMath.snap(185, to: 2.5, in: 0...1000) == 185)
        #expect(StepperMath.snap(4000, to: 2.5, in: 0...1000) == 1000)
        #expect(StepperMath.snap(0, to: 1, in: 1...10) == 1)
        #expect(StepperMath.snap(12, to: 1, in: 1...10) == 10)
    }

    @Test func canStepStateAtTheLimits() {
        #expect(!StepperMath.canDecrement(0, in: 0...999))
        #expect(StepperMath.canIncrement(0, in: 0...999))
        #expect(StepperMath.canDecrement(999, in: 0...999))
        #expect(!StepperMath.canIncrement(999, in: 0...999))
        #expect(StepperMath.canDecrement(500, in: 0...999))
        #expect(StepperMath.canIncrement(500, in: 0...999))
        #expect(!StepperMath.canIncrement(2000.0, in: 0...2000))
        #expect(!StepperMath.canDecrement(0.0, in: 0...2000))
    }

    @Test func formatsRepsAndWeight() {
        let weight = ValueStepper<Double, FloatingPointFormatStyle<Double>>.weightFormat.locale(enUS)
        #expect(weight.format(62.5) == "62.5")
        #expect(weight.format(60) == "60")
        #expect(weight.format(0) == "0")
        #expect(IntegerFormatStyle<Int>.number.locale(enUS).format(8) == "8")
    }
}
