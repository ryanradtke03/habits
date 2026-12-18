import Foundation

/// A template while it is being written in the editor. Nothing is stored until it is saved, so
/// cancelling leaves no trace.
struct TemplateDraft: Equatable {
    /// Exactly what was typed.
    var title = ""

    /// What is saved: the title as typed, without the spaces around it.
    var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// True when there is nothing in it worth keeping. Spaces alone don't count.
    var isEmpty: Bool {
        trimmedTitle.isEmpty
    }

    static let maxTitleLength = 40

    /// Why a title can't be saved.
    enum TitleProblem: Equatable {
        case missing
        case tooLong
        case duplicate

        /// One line for the user.
        var message: String {
            switch self {
            case .missing: "Give the template a title"
            case .tooLong: "Use \(TemplateDraft.maxTitleLength) characters or fewer"
            case .duplicate: "A template with this name exists"
            }
        }
    }

    /// What is wrong with the title, or nil if it can be saved. Upper and lower case count as the
    /// same name, and so do spaces around it.
    func titleProblem(existingTitles: [String]) -> TitleProblem? {
        let title = trimmedTitle
        if title.isEmpty { return .missing }
        if title.count > Self.maxTitleLength { return .tooLong }
        let isTaken = existingTitles.contains {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).localizedCaseInsensitiveCompare(title) == .orderedSame
        }
        return isTaken ? .duplicate : nil
    }
}
