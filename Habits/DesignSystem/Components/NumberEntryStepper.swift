import SwiftUI

/// A − value + stepper whose number can also be typed: tap it to open the number pad. For values
/// that can be far apart, such as a weight. `ValueStepper` is the one without typing.
///
/// Typed numbers move to the nearest step within the range, or to the nearest `typedStep` when that
/// is finer: − and + can go by 5 while 62.5 can still be typed. Holding − or + keeps stepping.
struct NumberEntryStepper: View {
    private let label: String
    @Binding private var value: Double?
    private let step: Double
    private let typedStep: Double
    private let range: ClosedRange<Double>
    @Environment(\.isOpeningNumberPad) private var isOpeningNumberPad

    /// Only what is being typed now. The value itself is the field's prompt, so a tap starts a new
    /// number instead of editing the old one digit by digit.
    @State private var typed = ""
    /// What deleting everything typed goes back to.
    @State private var valueBeforeTyping: Double?
    /// Bumped on every tap of − or +, for the haptic.
    @State private var stepCount = 0
    @FocusState private var isFocused: Bool

    /// - Parameters:
    ///   - label: What the number is, e.g. "Weight in pounds". Read by VoiceOver.
    ///   - value: The number, or nil while there is none. Then it shows a dash, and + starts from
    ///     the lowest value.
    ///   - step: How far one tap moves the number.
    ///   - typedStep: What typed numbers are rounded to. Leave it out to round them to `step`.
    ///   - range: The allowed numbers.
    init(
        _ label: String, value: Binding<Double?>, step: Double, typedStep: Double? = nil, range: ClosedRange<Double>
    ) {
        self.label = label
        self._value = value
        self.step = step
        self.typedStep = typedStep ?? step
        self.range = range
    }

    /// For whole numbers, such as reps.
    init(_ label: String, value: Binding<Int>, range: ClosedRange<Int>) {
        self.init(
            label,
            value: Binding {
                Double(value.wrappedValue)
            } set: { newValue in
                if let newValue { value.wrappedValue = Int(newValue) }
            },
            step: 1,
            range: Double(range.lowerBound)...Double(range.upperBound)
        )
    }

    var body: some View {
        let current = value ?? range.lowerBound

        HStack(spacing: 0) {
            stepButton(
                systemImage: "minus", name: "Decrease \(label.lowercased())",
                enabled: value != nil && StepperMath.canDecrement(current, in: range)
            ) {
                StepperMath.decrement(value ?? range.lowerBound, by: step, in: range)
            }
            field
            stepButton(
                systemImage: "plus", name: "Increase \(label.lowercased())",
                enabled: StepperMath.canIncrement(current, in: range)
            ) {
                StepperMath.increment(value ?? range.lowerBound, by: step, in: range)
            }
        }
        .background(Color.ds.fillStrong, in: .rect(cornerRadius: Radius.control))
        .dsHaptic(.setLogged, trigger: stepCount)
    }

    private var text: String { value.map(Self.format) ?? "–" }

    private var field: some View {
        // As wide as the longest number, so the buttons don't move under the finger.
        Text(
            Self.format(range.upperBound - typedStep).count > Self.format(range.upperBound).count
                ? Self.format(range.upperBound - typedStep) : Self.format(range.upperBound)
        )
        .hidden()
        .accessibilityHidden(true)
        .lineLimit(1)
        .fixedSize()
        .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
        .overlay {
            TextField(
                label,
                text: $typed,
                prompt: Text(text).foregroundStyle(isFocused ? Color.ds.textSecondary : Color.ds.text)
            )
            .focused($isFocused)
            .keyboardType(typedStep.rounded() == typedStep ? .numberPad : .decimalPad)
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.ds.text)
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            .accessibilityLabel(label)
            .accessibilityValue(text)
        }
        .font(Font.ds.headline.monospacedDigit())
        .onTapGesture { isFocused = true }
        .onChange(of: isFocused) {
            typed = ""
            valueBeforeTyping = value
            if isFocused { isOpeningNumberPad?.wrappedValue = true }
        }
        .onChange(of: typed) {
            guard isFocused else { return }
            if typed.isEmpty {
                value = valueBeforeTyping
            } else if let number = try? Double(typed, format: .number) {
                value = StepperMath.snap(number, to: typedStep, in: range)
            }
        }
    }

    private func stepButton(
        systemImage: String, name: String, enabled: Bool, next: @escaping () -> Double
    ) -> some View {
        Button {
            let newValue = next()
            valueBeforeTyping = newValue
            typed = ""
            value = newValue
            stepCount += 1
        } label: {
            Image(systemName: systemImage)
                .font(Font.ds.headline)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .foregroundStyle(enabled ? AnyShapeStyle(Color.ds.primary) : AnyShapeStyle(Color.ds.textSecondary))
        .disabled(!enabled)
        .accessibilityLabel(name)
    }

    private static func format(_ number: Double) -> String {
        number.formatted(.number.precision(.fractionLength(0...2)))
    }
}

extension EnvironmentValues {
    /// Set to true when the number pad is about to open for a `NumberEntryStepper`, so a screen can
    /// keep what comes after it in view.
    @Entry var isOpeningNumberPad: Binding<Bool>?
}

#Preview {
    @Previewable @State var reps = 10
    @Previewable @State var weight: Double?

    VStack(spacing: Spacing.lg) {
        NumberEntryStepper("Reps", value: $reps, range: 1...100)
        NumberEntryStepper("Weight in pounds", value: $weight, step: 2.5, range: 0...1000)
        NumberEntryStepper("Weight in pounds", value: $weight, step: 2.5, range: 0...1000)
            .dynamicTypeSize(.accessibility5)
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
