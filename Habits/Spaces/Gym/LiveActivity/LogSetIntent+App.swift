import AppIntents
import Foundation

extension LogSetIntent {
    /// Logs the set shown on the Live Activity. Does nothing if that workout is no longer in progress.
    @MainActor
    func perform() async throws -> some IntentResult {
        guard let store = GymStore.forIntents,
            let session = UUID(uuidString: sessionID), let exercise = UUID(uuidString: exerciseID)
        else { return .result() }
        try store.logPlannedSet(session: session, exercise: exercise, reps: reps, weight: weight)
        return .result()
    }
}
