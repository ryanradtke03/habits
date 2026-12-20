import Foundation

/// What the user typed in the search field, and the rules for what it finds.
///
/// Matching ignores case and accents. Words can be in any order, so "incline press" finds
/// "Chest press (Incline machine)", but they must all be in the same title or the same exercise.
struct GymSearch: Equatable {
    /// The typed text without the spaces around it.
    let text: String
    private let words: [String]

    /// Nil when nothing but spaces was typed: then there is nothing to search for.
    init?(_ input: String) {
        text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        // Splitting at punctuation too makes "pull up" and "pull-up" find the same exercise.
        words = text.components(separatedBy: .alphanumerics.inverted).filter { !$0.isEmpty }
    }

    func matches(_ candidate: String) -> Bool {
        if candidate.localizedStandardContains(text) { return true }
        return !words.isEmpty && words.allSatisfy { candidate.localizedStandardContains($0) }
    }

    /// True when the exercise's movement and variant match.
    func matches(_ exercise: ExerciseDef) -> Bool {
        matches(exercise.displayName)
    }

    /// True when the typed text is the exercise's whole name, not only a part of it.
    func isName(of exercise: ExerciseDef) -> Bool {
        [exercise.listName, exercise.displayName].contains {
            $0.localizedCaseInsensitiveCompare(text) == .orderedSame
        }
    }

    /// True when the workout's title or one of its exercises (movement and variant) matches.
    func matches(_ session: Session) -> Bool {
        matches(session.title) || matchesAny(of: session.groups.flatMap(\.exercises).compactMap(\.exerciseDef))
    }

    /// True when the template's title or one of its exercises (movement and variant) matches.
    func matches(_ template: WorkoutTemplate) -> Bool {
        matches(template.title) || matchesAny(of: template.groups.flatMap(\.exercises).compactMap(\.exerciseDef))
    }

    private func matchesAny(of exercises: [ExerciseDef]) -> Bool {
        exercises.contains { matches($0) }
    }
}
