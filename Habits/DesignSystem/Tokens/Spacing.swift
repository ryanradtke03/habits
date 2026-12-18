import SwiftUI

/// Spacing tokens, in points. Use these for every padding and stack spacing value.
enum Spacing {
    /// 4. Text line gaps.
    static let xs: CGFloat = 4
    /// 8. Header to section.
    static let sm: CGFloat = 8
    /// 12. Inside rows.
    static let md: CGFloat = 12
    /// 16. Screen margins.
    static let lg: CGFloat = 16
    /// 20. Row side padding.
    static let xl: CGFloat = 20
    /// 28. Between sections.
    static let section: CGFloat = 28

    /// 44. The smallest width and height of anything tappable (Apple's minimum).
    static let minTapTarget: CGFloat = 44

    /// 28. Width of the leading icon column in a list row, so row text lines up whether or not
    /// a row has an icon. Scales with Dynamic Type where it is used.
    static let rowIcon: CGFloat = 28

    /// Every spacing value with its token name, for the design catalog.
    static let all: [(name: String, value: CGFloat)] = [
        ("xs", xs), ("sm", sm), ("md", md), ("lg", lg), ("xl", xl), ("section", section),
    ]
}
