import SwiftUI

/// Follows a drag of an exercise or group in the template editor, and knows where it would land.
///
/// Row positions are kept in the space of the scrolling content, so they stay true while it
/// scrolls. The finger is kept in screen space, because it can rest while the content moves.
@Observable @MainActor
final class TemplateReorderController {
    enum Item: Equatable {
        case exercise(TemplateDraft.Exercise.ID)
        case group(TemplateDraft.Group.ID)
    }

    enum Target: Equatable {
        case exercise(TemplateDraft.ExerciseGap)
        case group(Int)
    }

    enum Part: Hashable {
        case group(TemplateDraft.Group.ID)
        case exercise(TemplateDraft.Exercise.ID)
        /// The "Add Exercise" row, which comes after a group's last exercise.
        case addExercise(TemplateDraft.Group.ID)
    }

    /// The coordinate space of the scrolling content, for `frames`.
    static let contentSpace = "template-editor-content"
    /// How near to the top or bottom the finger starts scrolling.
    private static let scrollEdge = 2 * Spacing.minTapTarget
    /// The fastest scrolling, in points per second.
    private static let maxScrollSpeed: CGFloat = 900

    private(set) var dragged: Item?
    private var fingerY: CGFloat = 0

    var frames: [Part: CGRect] = [:]
    /// The scrolling content and the visible area, in screen space.
    var content = CGRect.zero
    var viewport = CGRect.zero

    /// The finger's height in the content.
    var contentY: CGFloat { fingerY - content.minY }

    /// Starts or continues a drag. A second finger on another handle is ignored.
    func drag(_ item: Item, to screenY: CGFloat) {
        guard dragged == nil || dragged == item else { return }
        dragged = item
        fingerY = screenY
    }

    func end(_ item: Item) {
        if dragged == item { dragged = nil }
    }

    /// Where the dragged item would land, and the height to draw the line at.
    func target(in draft: TemplateDraft) -> (target: Target, lineY: CGFloat)? {
        let layout = layout(of: draft)
        switch dragged {
        case .exercise: return layout.exerciseGap(at: contentY).map { (.exercise($0.gap), $0.lineY) }
        case .group: return layout.groupGap(at: contentY).map { (.group($0.gap), $0.lineY) }
        case nil: return nil
        }
    }

    /// Where to scroll after `seconds` with the finger near the top or bottom, as a distance from
    /// the top of the content. Nil when there is nothing to scroll.
    func scrollPosition(after seconds: CGFloat) -> CGFloat? {
        guard dragged != nil else { return nil }
        let above = max(viewport.minY + Self.scrollEdge - fingerY, 0)
        let below = max(fingerY - viewport.maxY + Self.scrollEdge, 0)
        let speed = min(max((below - above) / Self.scrollEdge, -1), 1) * Self.maxScrollSpeed
        let current = viewport.minY - content.minY
        let end = max(content.height - viewport.height, 0)
        let next = min(max(current + speed * seconds, 0), end)
        return speed == 0 || next == current ? nil : next
    }

    /// Where to scroll so that `part` can be seen, or nil if it already can.
    func scrollPosition(showing part: Part) -> CGFloat? {
        guard let frame = frames[part] else { return nil }
        let top = viewport.minY - content.minY
        if frame.minY >= top && frame.maxY <= top + viewport.height { return nil }
        return min(max(frame.minY - Spacing.lg, 0), max(content.height - viewport.height, 0))
    }

    private func layout(of draft: TemplateDraft) -> TemplateReorderLayout {
        TemplateReorderLayout(
            groups: draft.groups.compactMap { group in
                guard let frame = frames[.group(group.id)], let end = frames[.addExercise(group.id)] else { return nil }
                return TemplateReorderLayout.Group(
                    id: group.id,
                    frame: frame,
                    exercises: group.exercises.compactMap { frames[.exercise($0.id)] },
                    exercisesEnd: end.minY
                )
            },
            groupSpacing: Spacing.section
        )
    }
}

extension View {
    /// Tells `reorder` where this part of the editor is.
    func reorderFrame(
        _ part: TemplateReorderController.Part, in reorder: TemplateReorderController
    ) -> some View {
        onGeometryChange(for: CGRect.self) {
            $0.frame(in: .named(TemplateReorderController.contentSpace))
        } action: {
            reorder.frames[part] = $0
        }
    }

    /// Drags `item` with this view. `onDrop` runs when the finger lifts, but not when the system
    /// cancels the drag.
    func reorderDrag(
        _ item: TemplateReorderController.Item,
        with reorder: TemplateReorderController,
        onDrop: @escaping () -> Void
    ) -> some View {
        modifier(ReorderDragModifier(item: item, reorder: reorder, onDrop: onDrop))
    }
}

private struct ReorderDragModifier: ViewModifier {
    let item: TemplateReorderController.Item
    let reorder: TemplateReorderController
    let onDrop: () -> Void

    /// Resets by itself when the drag ends for any reason, unlike `onEnded`.
    @GestureState private var isDragging = false

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .highPriorityGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .updating($isDragging) { _, state, _ in state = true }
                    .onChanged { reorder.drag(item, to: $0.location.y) }
                    .onEnded { _ in
                        if reorder.dragged == item { onDrop() }
                    }
            )
            .onChange(of: isDragging) {
                if !isDragging { reorder.end(item) }
            }
    }
}

/// The grip that shows something can be dragged. VoiceOver moves the item with its actions.
struct ReorderHandle: View {
    let label: String
    /// Moves one place up or down. Nil when it is already at that end.
    let moveUp: (() -> Void)?
    let moveDown: (() -> Void)?

    var body: some View {
        Image(systemName: "line.3.horizontal")
            .font(Font.ds.body)
            .foregroundStyle(Color.ds.textSecondary)
            .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
            .contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Drag to move, or use the actions")
            .accessibilityActions {
                if let moveUp { Button("Move up", action: moveUp) }
                if let moveDown { Button("Move down", action: moveDown) }
            }
    }
}

/// The copy of the dragged item under the finger, and the line where it will land.
struct ReorderOverlay: View {
    let draft: TemplateDraft
    let reorder: TemplateReorderController

    var body: some View {
        // Two overlays, not a stack: a stack would grow to fit both and move them.
        Color.clear
            .overlay(alignment: .top) {
                if let row = draggedRow {
                    ListRow(row.title, subtitle: row.subtitle)
                        .background(Color.ds.fillStrong)
                        .background(Color.ds.bg)
                        .clipShape(.rect(cornerRadius: Radius.control))
                        .overlay { RoundedRectangle(cornerRadius: Radius.control).stroke(Color.ds.primary) }
                        .alignmentGuide(.top) { $0[VerticalAlignment.center] }
                        .offset(y: reorder.contentY)
                }
            }
            // On top, so the row under the finger never hides it.
            .overlay(alignment: .top) {
                if let target = reorder.target(in: draft) {
                    Capsule()
                        .fill(Color.ds.primary)
                        .frame(height: Spacing.xs)
                        .alignmentGuide(.top) { $0[VerticalAlignment.center] }
                        .offset(y: target.lineY)
                }
            }
            .padding(.horizontal, Spacing.lg)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var draggedRow: (title: String, subtitle: String)? {
        switch reorder.dragged {
        case .exercise(let id):
            let exercise = draft.groups.flatMap(\.exercises).first { $0.id == id }
            return exercise.map { ($0.definition.listName, $0.goal.text) }
        case .group(let id):
            guard let index = draft.groups.firstIndex(where: { $0.id == id }) else { return nil }
            let group = draft.groups[index]
            let count = group.exercises.count
            return (
                group.trimmedTitle.isEmpty ? "Group \(index + 1)" : group.trimmedTitle,
                count == 1 ? "1 exercise" : "\(count) exercises"
            )
        case nil:
            return nil
        }
    }
}
