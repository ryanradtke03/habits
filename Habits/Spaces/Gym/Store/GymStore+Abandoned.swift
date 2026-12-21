import Foundation

/// Workouts left running (10.1): after 8 hours with no new set, opening the app or the workout asks
/// whether to finish it.
extension Session {
    /// How long a workout can go without a new set before the app asks about it.
    static let abandonedAfter: TimeInterval = 8 * 3600

    /// True when it is still in progress and 8 hours have passed since the last set, or since it
    /// started if no set was logged.
    func isAbandoned(now: Date = .now) -> Bool {
        status == .inProgress && now.timeIntervalSince(lastActivityAt) >= Self.abandonedAfter
    }
}

extension GymStore {
    /// The workout in progress, if it looks abandoned and the user hasn't chosen to keep going with
    /// it since the app opened.
    func abandonedSession(now: Date = .now) throws -> Session? {
        guard let session = try inProgressSession(), session.isAbandoned(now: now),
            !keptGoing.contains(session.uuid)
        else { return nil }
        return session
    }

    /// Stops asking about this workout until the app is opened again.
    func keepGoing(with session: Session) {
        keptGoing.insert(session.uuid)
    }

    /// Finishes a forgotten workout at its last set, not now, so its duration stays true. With no
    /// sets it finishes when it started.
    func finishAbandoned(_ session: Session) throws {
        try finish(session, at: session.lastActivityAt)
    }

    /// Deletes a workout with no sets logged. One with sets must be finished instead.
    ///
    /// Throws `GymStoreError.workoutHasSets` if any set was logged. If saving fails, it stays and the
    /// error is thrown.
    func discard(_ session: Session) throws {
        guard session.setsLogged == 0 else { throw GymStoreError.workoutHasSets }
        try delete(session)
    }
}
