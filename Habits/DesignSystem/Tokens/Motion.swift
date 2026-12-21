import SwiftUI

/// Animation presets. With Reduce Motion on, every preset becomes a short fade.
///
/// In a view, prefer `.dsAnimation(_:value:)` or `withMotion(_:reduceMotion:_:)` with
/// `@Environment(\.accessibilityReduceMotion)` so the fallback applies automatically.
enum Motion: CaseIterable, Sendable {
    /// `.smooth`. Expand and collapse, sheet content.
    case standard
    /// `.snappy`. Tab switches, button presses.
    case quick
    /// `.bouncy`. A set row appearing.
    case bounce

    /// What every preset becomes under Reduce Motion.
    static let reducedFade = Animation.easeInOut(duration: 0.2)

    /// 0.96. How far a button shrinks while pressed. Under Reduce Motion buttons don't scale.
    static let pressedScale: CGFloat = 0.96
    /// 0.8. A button's opacity while pressed.
    static let pressedOpacity: Double = 0.8

    /// The spring for this preset.
    var animation: Animation {
        switch self {
        case .standard: .smooth
        case .quick: .snappy
        case .bounce: .bouncy
        }
    }

    /// How a new set row appears: it springs in from slightly smaller. A fade under Reduce Motion.
    static func setRowAppear(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .scale(scale: 0.85, anchor: .top).combined(with: .opacity)
    }

    /// How a number changes in place: its digits roll. A fade under Reduce Motion.
    static func rollingNumber(reduceMotion: Bool) -> ContentTransition {
        reduceMotion ? .opacity : .numericText()
    }

    /// The animation to run, honoring Reduce Motion.
    func animation(reduceMotion: Bool) -> Animation {
        reduceMotion ? Self.reducedFade : animation
    }
}

/// Runs `body` with a motion preset, honoring Reduce Motion.
func withMotion<Result>(_ motion: Motion, reduceMotion: Bool, _ body: () throws -> Result) rethrows -> Result {
    try withAnimation(motion.animation(reduceMotion: reduceMotion), body)
}

extension View {
    /// Animates changes to `value` with a motion preset, falling back to a fade under Reduce Motion.
    func dsAnimation(_ motion: Motion, value: some Equatable) -> some View {
        modifier(DSAnimationModifier(motion: motion, value: value))
    }
}

private struct DSAnimationModifier<Value: Equatable>: ViewModifier {
    let motion: Motion
    let value: Value

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(motion.animation(reduceMotion: reduceMotion), value: value)
    }
}
