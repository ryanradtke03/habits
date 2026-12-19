import SwiftUI

/// The pure stepping math behind `ValueStepper`: move by a step and clamp to a range.
enum StepperMath {
    /// `value` moved up by `step`, clamped to `range`.
    static func increment<Value: Strideable>(
        _ value: Value, by step: Value.Stride, in range: ClosedRange<Value>
    ) -> Value {
        clamp(value.advanced(by: step), to: range)
    }

    /// `value` moved down by `step`, clamped to `range`. Stepping 2.5 from 1.0 with a minimum
    /// of 0 lands on 0.
    static func decrement<Value: Strideable>(
        _ value: Value, by step: Value.Stride, in range: ClosedRange<Value>
    ) -> Value {
        clamp(value.advanced(by: -step), to: range)
    }

    /// Whether stepping up would change `value`.
    static func canIncrement<Value: Comparable>(_ value: Value, in range: ClosedRange<Value>) -> Bool {
        value < range.upperBound
    }

    /// Whether stepping down would change `value`.
    static func canDecrement<Value: Comparable>(_ value: Value, in range: ClosedRange<Value>) -> Bool {
        value > range.lowerBound
    }

    /// `value` limited to `range`.
    static func clamp<Value: Comparable>(_ value: Value, to range: ClosedRange<Value>) -> Value {
        min(max(value, range.lowerBound), range.upperBound)
    }

    /// `value` moved to the nearest step up from the bottom of `range`, and clamped to it. With a
    /// step of 2.5 from 0, 46 becomes 45.
    static func snap(_ value: Double, to step: Double, in range: ClosedRange<Double>) -> Double {
        let steps = ((clamp(value, to: range) - range.lowerBound) / step).rounded()
        return clamp(range.lowerBound + steps * step, to: range)
    }
}

/// A − value + stepper for reps and weight in set rows.
///
/// Works for any `Strideable` value with a signed stride (`Int`, `Double`). Each tap moves the
/// value by `step`, clamped to `range`; a button disables at its limit. VoiceOver reads the
/// whole control as one adjustable element ("Reps, 8"), swiped up or down to step.
struct ValueStepper<Value: Strideable, Format: FormatStyle>: View
where Value.Stride: SignedNumeric, Format.FormatInput == Value, Format.FormatOutput == String {
    let label: String
    @Binding var value: Value
    let step: Value.Stride
    let range: ClosedRange<Value>
    let format: Format

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Bumped on every user step, so the haptic plays for steps but not outside changes.
    @State private var stepCount = 0

    /// - Parameters:
    ///   - label: What the value is, e.g. "Reps". Used in accessibility labels.
    ///   - value: The value to edit.
    ///   - step: How far one tap moves the value.
    ///   - range: The allowed values; steps clamp to it.
    ///   - format: How the value is shown and read aloud.
    init(_ label: String, value: Binding<Value>, step: Value.Stride, range: ClosedRange<Value>, format: Format) {
        self.label = label
        self._value = value
        self.step = step
        self.range = range
        self.format = format
    }

    private var canDecrement: Bool { StepperMath.canDecrement(value, in: range) }
    private var canIncrement: Bool { StepperMath.canIncrement(value, in: range) }
    private var formattedValue: String { format.format(value) }

    var body: some View {
        HStack(spacing: 0) {
            stepButton(systemImage: "minus", name: "Decrease \(label.lowercased())", enabled: canDecrement) {
                StepperMath.decrement(value, by: step, in: range)
            }

            Text(formattedValue)
                .font(Font.ds.headline.monospacedDigit())
                .foregroundStyle(Color.ds.text)
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: Spacing.minTapTarget)
                .contentTransition(reduceMotion ? .opacity : .numericText())
                .dsAnimation(.quick, value: value)

            stepButton(systemImage: "plus", name: "Increase \(label.lowercased())", enabled: canIncrement) {
                StepperMath.increment(value, by: step, in: range)
            }
        }
        .background(Color.ds.fillStrong, in: .rect(cornerRadius: Radius.control))
        .dsHaptic(.setLogged, trigger: stepCount)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(formattedValue)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: apply(StepperMath.increment(value, by: step, in: range))
            case .decrement: apply(StepperMath.decrement(value, by: step, in: range))
            @unknown default: break
            }
        }
    }

    private func stepButton(
        systemImage: String, name: String, enabled: Bool, next: @escaping () -> Value
    ) -> some View {
        Button {
            apply(next())
        } label: {
            Image(systemName: systemImage)
                .font(Font.ds.headline)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(enabled ? AnyShapeStyle(Color.ds.primary) : AnyShapeStyle(Color.ds.textSecondary))
        .disabled(!enabled)
        .accessibilityLabel(name)
    }

    private func apply(_ newValue: Value) {
        guard newValue != value else { return }
        value = newValue
        stepCount += 1
    }
}

extension ValueStepper where Value == Int, Format == IntegerFormatStyle<Int> {
    /// A whole-number stepper (reps), shown as "8". Defaults to step 1 in 0...999.
    init(_ label: String, value: Binding<Int>, step: Int = 1, range: ClosedRange<Int> = 0...999) {
        self.init(label, value: value, step: step, range: range, format: .number)
    }
}

extension ValueStepper where Value == Double, Format == FloatingPointFormatStyle<Double> {
    /// The default weight format: up to two decimals, so 62.5 shows "62.5" and 60 shows "60".
    static var weightFormat: FloatingPointFormatStyle<Double> { .number.precision(.fractionLength(0...2)) }

    /// A decimal stepper (weight), shown as "62.5". Defaults to step 2.5 in 0...2000.
    init(_ label: String, value: Binding<Double>, step: Double = 2.5, range: ClosedRange<Double> = 0...2000) {
        self.init(label, value: value, step: step, range: range, format: Self.weightFormat)
    }
}

#Preview {
    @Previewable @State var reps = 8
    @Previewable @State var weight = 62.5
    @Previewable @State var atMin = 0
    @Previewable @State var bigWeight = 1000.0

    VStack(spacing: Spacing.lg) {
        ValueStepper("Reps", value: $reps)
        ValueStepper("Weight", value: $weight)
        ValueStepper("Reps", value: $atMin)
        ValueStepper("Weight", value: $bigWeight)
            .dynamicTypeSize(.accessibility5)
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
