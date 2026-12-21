import Foundation
import SwiftData

/// How exercise names are compared to spot duplicates: case, accents, spaces and punctuation
/// don't count, so "Chest Press", "chest  press" and "Chest-press" are the same.
enum ExerciseName {
    static func normalized(_ text: String?) -> String {
        (text ?? "")
            .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .unicodeScalars
            .filter(CharacterSet.alphanumerics.contains)
            .map(String.init)
            .joined()
    }

    /// The movement and variant together. Two exercises with the same key are possible duplicates.
    static func key(of exercise: ExerciseDef) -> String {
        normalized(exercise.movement) + "|" + normalized(exercise.variant)
    }
}

/// How much one exercise is used.
struct ExerciseUsage: Equatable {
    var sessions = 0
    var templates = 0
    var lastUsedAt: Date?

    init(sessions: Int = 0, templates: Int = 0, lastUsedAt: Date? = nil) {
        self.sessions = sessions
        self.templates = templates
        self.lastUsedAt = lastUsedAt
    }

    init(_ exercise: ExerciseDef) {
        self.init(of: [exercise])
    }

    /// The workouts and templates that use any of `exercises`, each counted once.
    init(of exercises: [ExerciseDef]) {
        let sessions = exercises.flatMap(\.sessionExercises).compactMap { $0.group?.session }
        let templates = exercises.flatMap(\.templateExercises).compactMap { $0.group?.template }
        self.sessions = Set(sessions.map(\.persistentModelID)).count
        self.templates = Set(templates.map(\.persistentModelID)).count
        lastUsedAt = sessions.map(\.createdAt).max()
    }

    var isUsed: Bool { sessions + templates > 0 }

    /// "Used 12 times · last used Dec 11", or "Not used yet". Templates only: "In 2 templates".
    func summary(now: Date = .now, calendar: Calendar = .current) -> String {
        if sessions > 0 {
            let times = sessions == 1 ? "Used once" : "Used \(sessions) times"
            return "\(times) · \(TemplateSummary.lastUsed(lastUsedAt, now: now, calendar: calendar).lowercasedFirst)"
        }
        return templates > 0 ? "In \(GymBackup.count(templates, "template")), not done yet" : "Not used yet"
    }

    /// "Used in 12 sessions and 2 templates", for why an exercise can't be deleted.
    var inUseText: String {
        let parts = [
            sessions > 0 ? GymBackup.count(sessions, "session") : nil,
            templates > 0 ? GymBackup.count(templates, "template") : nil,
        ].compactMap { $0 }
        return "Used in " + parts.joined(separator: " and ")
    }

    /// "Updates 3 templates and 12 sessions", for what a merge changes.
    var mergeImpactText: String {
        "Updates \(GymBackup.count(templates, "template")) and \(GymBackup.count(sessions, "session"))"
    }
}

/// One movement in the Exercises list, with its variants under it.
struct MovementSection: Identifiable {
    let movement: String
    let exercises: [ExerciseDef]

    var id: String { ExerciseName.normalized(movement) + movement }
}

/// Orders the exercise library for the Exercises list.
enum ExerciseLibrary {
    /// A–Z by movement; under each, the one with no variant first, then variants A–Z. Movements
    /// that differ only in case or spacing share a section.
    static func sections(for exercises: [ExerciseDef]) -> [MovementSection] {
        let byMovement = Dictionary(grouping: exercises) { ExerciseName.normalized($0.movement) }
        return byMovement.values
            .map { group in
                let sorted = group.sorted { lhs, rhs in
                    let left = lhs.variant ?? "", right = rhs.variant ?? ""
                    if left.isEmpty != right.isEmpty { return left.isEmpty }
                    return left.localizedStandardCompare(right) == .orderedAscending
                }
                return MovementSection(movement: sorted[0].movement, exercises: sorted)
            }
            .sorted { $0.movement.localizedStandardCompare($1.movement) == .orderedAscending }
    }

    /// Groups of two or more exercises whose names match once case, spaces and punctuation are
    /// ignored, in A–Z order.
    static func possibleDuplicates(in exercises: [ExerciseDef]) -> [[ExerciseDef]] {
        Dictionary(grouping: exercises, by: ExerciseName.key)
            .values
            .filter { $0.count > 1 }
            .map { $0.sorted { $0.createdAt < $1.createdAt } }
            .sorted { $0[0].listName.localizedStandardCompare($1[0].listName) == .orderedAscending }
    }
}

extension String {
    /// "updates 3 templates" from "Updates 3 templates".
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
