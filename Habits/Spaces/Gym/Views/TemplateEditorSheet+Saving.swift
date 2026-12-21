import SwiftUI

// MARK: - Saving

extension TemplateEditorSheet {
    var sheetTitle: String {
        switch target {
        case .newTemplate: "Create template"
        case .template: "Edit template"
        case .plan: "Edit plan"
        }
    }

    var existingTitles: [String] {
        switch target {
        case .newTemplate: (try? store.templateTitles()) ?? []
        case .template(let template): (try? store.templateTitles(except: template)) ?? []
        // A workout's title isn't edited here.
        case .plan: []
        }
    }

    var saveFailedTitle: String {
        isPlan ? "Couldn't save the plan" : "Couldn't save the template"
    }

    /// "Remove Bench Press?" or "Remove 2 exercises?"
    var removingSetsTitle: String {
        removingSets.count == 1
            ? "Remove \(removingSets[0].definition.listName)?" : "Remove \(removingSets.count) exercises?"
    }

    /// What to fix in the title. An empty one isn't called wrong before Save is tapped.
    var titleError: String? {
        if isSaved || (draft.trimmedTitle.isEmpty && checked == nil) { return nil }
        return draft.titleProblem(existingTitles: existingTitles)?.message
    }

    /// Saves and closes, or shows everything that needs fixing and goes to the first of it.
    func save() {
        save(confirmed: false)
    }

    /// - Parameter confirmed: The user agreed to delete the logged sets of the exercises removed.
    func save(confirmed: Bool) {
        // A second tap while the sheet is closing must not save again.
        guard !isSaved else { return }
        removingSets = []
        if let part = draft.firstPartToFix(existingTitles: existingTitles) {
            checked = draft.partIDs
            failedChecks += 1
            show(part)
            return
        }
        if !confirmed {
            let removing = draft.removedExercisesWithSets(since: original)
            guard removing.isEmpty else {
                focus = nil
                removingSets = removing
                return
            }
        }
        isSaved = true
        do {
            switch target {
            case .newTemplate:
                onSave(try store.createTemplate(from: draft))
            case .template(let template):
                try store.update(template, to: draft)
                onSave(template)
            case .plan(let session):
                try store.updatePlan(of: session, to: draft)
            }
            dismiss()
        } catch {
            isSaved = false
            saveFailed = true
        }
    }

    func show(_ part: TemplateDraft.Part) {
        closeSwipe()
        switch part {
        case .title:
            focus = .title
        case .groups:
            focus = nil
            announce(TemplateDraft.noGroupsMessage)
        case .group(let id):
            let problem = draft.groups.first { $0.id == id }?.problems.first
            if problem == .missingTitle || problem == .titleTooLong {
                focus = .groupTitle(id)
            } else {
                focus = nil
                scroll(to: .group(id))
            }
        case .exercise(let id):
            focus = nil
            scroll(to: .exercise(id))
        }
    }

    func scroll(to part: TemplateReorderController.Part) {
        guard let y = reorder.scrollPosition(showing: part) else { return }
        withMotion(.standard, reduceMotion: reduceMotion) { scrollPosition.scrollTo(y: y) }
    }
}
