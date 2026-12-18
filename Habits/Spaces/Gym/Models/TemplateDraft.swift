import Foundation

/// A template while it is being written in the editor. Nothing is stored until it is saved, so
/// cancelling leaves no trace.
struct TemplateDraft: Equatable {
    /// Exactly what was typed.
    var title = ""

    /// True when there is nothing in it worth keeping. Spaces alone don't count.
    var isEmpty: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
