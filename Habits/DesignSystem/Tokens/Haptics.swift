import SwiftUI

/// Haptic presets, played with `.dsHaptic(_:trigger:)`.
enum Haptic: CaseIterable, Sendable {
    /// Light impact. Logging a set.
    case setLogged
    /// Success. Finishing a workout.
    case finish
    /// Warning. Destructive confirmations.
    case warning

    var feedback: SensoryFeedback {
        switch self {
        case .setLogged: .impact(weight: .light)
        case .finish: .success
        case .warning: .warning
        }
    }
}

extension View {
    /// Plays a haptic preset whenever `trigger` changes.
    func dsHaptic(_ haptic: Haptic, trigger: some Equatable) -> some View {
        sensoryFeedback(haptic.feedback, trigger: trigger)
    }
}
