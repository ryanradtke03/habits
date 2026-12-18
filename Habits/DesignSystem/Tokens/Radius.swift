import SwiftUI

/// Corner radius tokens. Nested shapes are concentric: use `concentric(in:padding:)` for any
/// shape inset inside another rounded shape.
enum Radius {
    /// 26. Grouped sections.
    static let section: CGFloat = 26
    /// 12. Steppers, inputs.
    static let control: CGFloat = 12
    /// Capsule. Buttons, tab bar.
    static let pill = Capsule()

    /// The radius for a shape inset by `padding` inside a shape with radius `outer`, so their
    /// curves stay parallel: outer minus padding, never below zero.
    static func concentric(in outer: CGFloat, padding: CGFloat) -> CGFloat {
        max(outer - padding, 0)
    }

    /// Every fixed radius with its token name, for the design catalog.
    static let all: [(name: String, value: CGFloat)] = [("section", section), ("control", control)]
}
