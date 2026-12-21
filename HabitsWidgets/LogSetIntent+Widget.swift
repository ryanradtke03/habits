import AppIntents

extension LogSetIntent {
    /// Never runs here: the system runs a `LiveActivityIntent` in the app's process.
    func perform() async throws -> some IntentResult {
        .result()
    }
}
