import SwiftUI

/// Haptic presets, played with `.dsHaptic(_:trigger:)`.
enum Haptic: CaseIterable, Sendable {
    /// Light impact. Logging a set.
    case setLogged
    /// Success. Finishing a workout.
    case finish
    /// Warning. Destructive confirmations.
    case warning

    /// The `UserDefaults` key of the Haptics setting. Off means no preset plays.
    static let settingKey = "settings.haptics"

    var feedback: SensoryFeedback {
        switch self {
        case .setLogged: .impact(weight: .light)
        case .finish: .success
        case .warning: .warning
        }
    }
}

extension View {
    /// Plays a haptic preset whenever `trigger` changes, unless haptics are off in Settings.
    func dsHaptic(_ haptic: Haptic, trigger: some Equatable) -> some View {
        modifier(HapticModifier(haptic: haptic, trigger: trigger) { _, _ in true })
    }

    /// Plays a haptic preset each time `condition` becomes true, e.g. when a dialog opens, unless
    /// haptics are off in Settings.
    func dsHaptic(_ haptic: Haptic, when condition: Bool) -> some View {
        modifier(HapticModifier(haptic: haptic, trigger: condition) { _, isTrue in isTrue })
    }
}

private struct HapticModifier<Trigger: Equatable>: ViewModifier {
    let haptic: Haptic
    let trigger: Trigger
    let shouldPlay: (Trigger, Trigger) -> Bool

    @AppStorage(Haptic.settingKey) private var isOn = true

    func body(content: Content) -> some View {
        content.sensoryFeedback(haptic.feedback, trigger: trigger) { old, new in
            isOn && shouldPlay(old, new)
        }
    }
}
