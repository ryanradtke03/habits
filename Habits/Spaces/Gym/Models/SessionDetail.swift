import Foundation
import SwiftData

/// Everything the session screen shows, copied out of a `Session` as plain values. Edit mode
/// changes a copy of it, so nothing is saved until `GymStore.update(_:to:)`.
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
        /// Its "Pick N" slot, if it is an option in one.
        var choiceID: UUID?
        var choicePick = 0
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

    /// Pass `GymStore.noteRevision` where notes are typed, so the copy is made again when one is
    /// saved.
    init(_ session: Session, noteRevision _: Int) {
        self.init(session)
    }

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

extension SessionDetail {
    /// The day and time it started, e.g. "Fri, Dec 11 · 5:30 PM".
    var startText: String {
        let day = startedAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        return "\(day) · \(startedAt.formatted(date: .omitted, time: .shortened))"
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
        choiceID = exercise.choiceID
        choicePick = exercise.choicePick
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

/// The summary numbers for one exercise.
struct ExerciseTotals: Equatable {
    let setsDone: Int
    let goalSets: Int
    let totalReps: Int
    /// The heaviest set. Nil when no set has a weight.
    let topWeight: Double?
    /// True when every logged set is bodyweight, so there is no top weight to show.
    let isBodyweight: Bool

    init(_ exercise: SessionDetail.Exercise) {
        let sets = exercise.sets
        setsDone = sets.count
        goalSets = exercise.goalSets
        totalReps = sets.reduce(0) { $0 + $1.reps }
        topWeight = sets.filter { !$0.isBodyweight }.compactMap(\.weight).max()
        isBodyweight = !sets.isEmpty && sets.allSatisfy(\.isBodyweight)
    }

    /// "3/4". Going past the goal is allowed, so this can read "5/4".
    var setsText: String { "\(setsDone)/\(goalSets)" }

    /// "3 of 4 sets". Going past the goal is allowed, so this can read "5 of 4 sets".
    var progressText: String { "\(setsDone) of \(goalSets) \(goalSets == 1 ? "set" : "sets")" }

    var isGoalMet: Bool { setsDone >= goalSets }

    /// "185 lb", "BW", or a dash when nothing was weighed.
    var topWeightText: String {
        topWeight.map { WeightText.pounds($0) } ?? (isBodyweight ? WeightText.bodyweight : "–")
    }

    /// What VoiceOver reads for all three numbers.
    var accessibilityLabel: String {
        var parts = ["\(setsDone) of \(goalSets) sets", "\(totalReps) total reps"]
        if let topWeight { parts.append("top weight \(WeightText.number(topWeight)) pounds") }
        return parts.joined(separator: ", ")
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

    /// The weight for a stepper, which has no "none": stepping down to 0 means no weight.
    var weightOrZero: Double {
        get { weight ?? 0 }
        set { weight = newValue > 0 ? newValue : nil }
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
