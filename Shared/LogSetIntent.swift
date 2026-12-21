import AppIntents
import Foundation

/// Logs the next planned set from the Live Activity without opening the app (L3).
///
/// A `LiveActivityIntent` always runs in the app's process. The app target's `perform()` writes
/// through `GymStore`; the widget extension's is a stub that never runs.
struct LogSetIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Log Set"
    static let isDiscoverable = false

    @Parameter(title: "Workout") var sessionID: String
    @Parameter(title: "Exercise") var exerciseID: String
    @Parameter(title: "Reps") var reps: Int
    @Parameter(title: "Weight") var weight: Double?

    init() {}

    init(sessionID: UUID, next: WorkoutActivityAttributes.NextSet) {
        self.sessionID = sessionID.uuidString
        exerciseID = next.exerciseID.uuidString
        reps = next.reps
        weight = next.weight
    }
}
