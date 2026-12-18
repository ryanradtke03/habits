import Foundation
import SwiftData

/// Everything the session screen shows, copied out of a `Session` as plain values.
///
/// Groups and exercises are in display order; sets are oldest first.
struct SessionDetail: Equatable {
    struct Group: Equatable, Identifiable {
        let id: PersistentIdentifier
        let title: String
        var note: String
        var exercises: [Exercise]
    }

    struct Exercise: Equatable, Identifiable {
        let id: PersistentIdentifier
        let name: String
        let goalSets: Int
        let goalReps: Int
        let goalWeight: Double?
        let isBodyweight: Bool
        var note: String
        var sets: [LoggedSet]
    }

    struct LoggedSet: Equatable, Identifiable {
        let id: PersistentIdentifier
        var reps: Int
        var weight: Double?
        let isBodyweight: Bool
        let loggedAt: Date
        var note: String
    }

    let title: String
    let status: SessionStatus
    let startedAt: Date
    let finishedAt: Date?
    var note: String
    var groups: [Group]

    init(_ session: Session) {
        title = session.title
        status = session.status
        startedAt = session.createdAt
        finishedAt = session.finishedAt
        note = session.note
        groups = session.orderedGroups.map { group in
            Group(
                id: group.persistentModelID,
                title: group.title,
                note: group.note,
                exercises: group.orderedExercises.map { Exercise($0) }
            )
        }
    }
}

extension SessionDetail.Exercise {
    init(_ exercise: SessionExercise) {
        id = exercise.persistentModelID
        name = exercise.exerciseDef?.displayName ?? "Deleted exercise"
        goalSets = exercise.goalSets
        goalReps = exercise.goalReps
        goalWeight = exercise.goalWeight
        isBodyweight = exercise.isBodyweight
        note = exercise.note
        sets = exercise.orderedSets.map { set in
            SessionDetail.LoggedSet(
                id: set.persistentModelID,
                reps: set.reps,
                weight: set.weight,
                isBodyweight: set.isBodyweight,
                loggedAt: set.loggedAt,
                note: set.note
            )
        }
    }

    /// The goal, e.g. "Goal 4 × 8 · 185 lb". No weight part when the goal has none.
    var goalText: String {
        let load = isBodyweight ? WeightText.bodyweight : goalWeight.map { WeightText.pounds($0) }
        return (["Goal \(goalSets) × \(goalReps)"] + [load].compactMap { $0 }).joined(separator: " · ")
    }
}

extension SessionDetail.LoggedSet {
    /// Reps and weight, e.g. "8 × 185 lb", "8 × BW", or "8 reps" when no weight was logged.
    var text: String {
        if isBodyweight { return "\(reps) × \(WeightText.bodyweight)" }
        if let weight { return "\(reps) × \(WeightText.pounds(weight))" }
        return repsText
    }

    /// What VoiceOver reads, with the symbols spelled out.
    func accessibilityLabel(number: Int) -> String {
        var load = ""
        if isBodyweight {
            load = ", bodyweight"
        } else if let weight {
            load = " at \(WeightText.number(weight)) pounds"
        }
        return ["Set \(number)", repsText + load, timeText, note].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var timeText: String { loggedAt.formatted(date: .omitted, time: .shortened) }

    private var repsText: String { reps == 1 ? "1 rep" : "\(reps) reps" }
}

/// How weights are written everywhere in Gym.
enum WeightText {
    static let bodyweight = "BW"

    /// "185 lb", "62.5 lb".
    static func pounds(_ weight: Double) -> String { "\(number(weight)) lb" }

    /// "185", "62.5".
    static func number(_ weight: Double) -> String { weight.formatted(.number.precision(.fractionLength(0...2))) }
}
