import Foundation

/// What the Live Activity should show for one workout: who it is for and its current numbers.
struct WorkoutActivitySnapshot: Equatable {
    var attributes: WorkoutActivityAttributes
    var state: WorkoutActivityAttributes.ContentState
}

extension WorkoutActivitySnapshot {
    /// The numbers for a workout as it stands now.
    init(session: Session) {
        let exercises = session.groups.flatMap(\.exercises)
        attributes = WorkoutActivityAttributes(
            sessionID: session.uuid, title: session.title, startedAt: session.createdAt)
        state = .init(
            setsDone: session.setsLogged,
            setsPlanned: exercises.reduce(0) { $0 + $1.goalSets },
            next: session.nextPlannedExercise.map(WorkoutActivityAttributes.NextSet.init))
    }
}

/// Starts, updates and ends the system Live Activity. Faked in tests.
protocol WorkoutActivityClient {
    /// The activity already running from an earlier launch, if any.
    func running() -> WorkoutActivitySnapshot?
    /// Starts an activity, ending any other. False if the system refused, e.g. Live Activities are off.
    func start(_ snapshot: WorkoutActivitySnapshot) -> Bool
    func update(_ state: WorkoutActivityAttributes.ContentState)
    /// Ends every activity and removes it from the screen.
    func end()
}

/// Keeps the Live Activity in step with the workout in progress (L1).
///
/// `GymStore` calls `sync` after every save with the workout in progress, or nil when there is none.
/// That one call covers starting, logging or deleting sets, Finish, discard, delete, and the
/// abandoned-workout prompt. Nothing is sent when the numbers haven't changed.
final class WorkoutActivityController {
    private let client: any WorkoutActivityClient
    /// What the activity on screen shows. Nil when none is running.
    private var shown: WorkoutActivitySnapshot?

    init(client: any WorkoutActivityClient) {
        self.client = client
        shown = client.running()
    }

    func sync(to desired: WorkoutActivitySnapshot?) {
        guard desired != shown else { return }
        guard let desired else {
            client.end()
            shown = nil
            return
        }
        if let shown, shown.attributes == desired.attributes {
            client.update(desired.state)
            self.shown = desired
        } else {
            if shown != nil { client.end() }
            shown = client.start(desired) ? desired : nil
        }
    }
}
