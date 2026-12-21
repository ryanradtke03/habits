import ActivityKit
import Foundation

/// The real `WorkoutActivityClient`: a local Live Activity, no push updates.
struct ActivityKitWorkoutClient: WorkoutActivityClient {
    private var activities: [Activity<WorkoutActivityAttributes>] {
        Activity<WorkoutActivityAttributes>.activities
    }

    func running() -> WorkoutActivitySnapshot? {
        guard let activity = activities.first(where: { $0.activityState == .active }) else { return nil }
        return WorkoutActivitySnapshot(attributes: activity.attributes, state: activity.content.state)
    }

    func start(_ snapshot: WorkoutActivitySnapshot) -> Bool {
        end()
        do {
            _ = try Activity.request(
                attributes: snapshot.attributes, content: .init(state: snapshot.state, staleDate: nil))
            return true
        } catch {
            return false
        }
    }

    func update(_ state: WorkoutActivityAttributes.ContentState) {
        for activity in activities {
            Task { await activity.update(.init(state: state, staleDate: nil)) }
        }
    }

    func end() {
        for activity in activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
