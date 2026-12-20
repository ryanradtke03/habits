import SwiftUI

extension View {
    /// Swipe left on a row to remove it: a short swipe shows a button, a long one removes it at
    /// once. For rows of a `GroupedSection`; inside a `List`, use the system's `swipeActions`.
    ///
    /// VoiceOver can't swipe, so also give the row an `accessibilityAction` that does the same.
    ///
    /// - Parameters:
    ///   - name: What is removed, e.g. "Dips". VoiceOver reads the button as "Remove Dips".
    ///   - id: The row's identity, for `openRow`.
    ///   - openRow: The row whose button is showing. Share it between rows so only one is open, and
    ///     set it to nil to close it.
    ///   - onRemove: Removes the row.
    func swipeToRemove<ID: Hashable>(
        _ name: String, id: ID, openRow: Binding<ID?>, onRemove: @escaping () -> Void
    ) -> some View {
        modifier(SwipeToRemoveModifier(name: name, id: id, openRow: openRow, onRemove: onRemove))
    }
}

/// The logic behind `swipeToRemove`, kept out of the view so it is easy to test.
enum SwipeToRemoveSpec {
    /// How wide the button is when it stays open.
    static let buttonWidth = 2 * Spacing.minTapTarget

    enum Outcome: Equatable {
        case close, open, remove
    }

    /// How far the row is moved. It never moves right of its place.
    static func offset(isOpen: Bool, translation: CGFloat) -> CGFloat {
        min((isOpen ? -buttonWidth : 0) + translation, 0)
    }

    /// What lifting the finger does. A quick flick counts as if it went on a little.
    static func outcome(offset: CGFloat, velocity: CGFloat, rowWidth: CGFloat) -> Outcome {
        if offset < -max(rowWidth / 2, buttonWidth) { return .remove }
        return offset + velocity * 0.1 < -buttonWidth / 2 ? .open : .close
    }
}

private struct SwipeToRemoveModifier<ID: Hashable>: ViewModifier {
    let name: String
    let id: ID
    @Binding var openRow: ID?
    let onRemove: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var translation: CGFloat = 0
    @State private var rowWidth: CGFloat = 0

    private var isOpen: Bool { openRow == id }
    private var offset: CGFloat { SwipeToRemoveSpec.offset(isOpen: isOpen, translation: translation) }
    private var willRemove: Bool {
        SwipeToRemoveSpec.outcome(offset: offset, velocity: 0, rowWidth: rowWidth) == .remove
    }

    func body(content: Content) -> some View {
        content
            .overlay {
                // While the button shows, a tap on the row only closes it.
                if isOpen {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture { settle(.close) }
                        .accessibilityHidden(true)
                }
            }
            .offset(x: offset)
            .overlay(alignment: .trailing) {
                if offset < 0 { button }
            }
            .clipped()
            .contentShape(.rect)
            .gesture(
                HorizontalPan(allowsRight: isOpen) { translation in
                    self.translation = translation
                } onEnd: { velocity in
                    settle(SwipeToRemoveSpec.outcome(offset: offset, velocity: velocity, rowWidth: rowWidth))
                }
            )
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                rowWidth = $0
            }
            .dsHaptic(.setLogged, when: willRemove)
    }

    private var button: some View {
        Button {
            settle(.remove)
        } label: {
            Image(systemName: "trash.fill")
                .font(Font.ds.body)
                .foregroundStyle(Color.ds.text)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.ds.destructive)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .frame(width: -offset)
        .accessibilityLabel("Remove \(name)")
    }

    private func settle(_ outcome: SwipeToRemoveSpec.Outcome) {
        withMotion(.quick, reduceMotion: reduceMotion) {
            translation = 0
            if outcome == .open {
                openRow = id
            } else if isOpen {
                openRow = nil
            }
            if outcome == .remove { onRemove() }
        }
    }
}

/// A sideways drag that leaves up and down to the scroll view. SwiftUI's `DragGesture` can't
/// choose a direction, so this uses UIKit's.
private struct HorizontalPan: UIGestureRecognizerRepresentable {
    /// Whether a drag may start to the right, to close an open row.
    let allowsRight: Bool
    let onChange: (CGFloat) -> Void
    /// Gets the speed, in points per second.
    let onEnd: (CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        context.coordinator.allowsRight = allowsRight
        return pan
    }

    func updateUIGestureRecognizer(_ pan: UIPanGestureRecognizer, context: Context) {
        context.coordinator.allowsRight = allowsRight
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        case .began, .changed: onChange(pan.translation(in: pan.view).x)
        case .ended: onEnd(pan.velocity(in: pan.view).x)
        // Cancelled by the system: go back to where the row was.
        case .cancelled, .failed: onChange(0)
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var allowsRight = false

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y) && (velocity.x < 0 || allowsRight)
        }
    }
}

#Preview {
    @Previewable @State var rows = ["Bench Press", "Cable Fly", "Dips"]
    @Previewable @State var openRow: String?

    GroupedSection("Swipe left") {
        ForEach(rows, id: \.self) { row in
            ListRow(row, subtitle: "3 × 10", showsChevron: true) {}
                .swipeToRemove(row, id: row, openRow: $openRow) { rows.removeAll { $0 == row } }
        }
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
