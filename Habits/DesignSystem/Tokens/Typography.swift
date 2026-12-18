import SwiftUI

/// Every text style, read as `Font.ds.name`.
///
/// All styles are SF Pro built on Dynamic Type text styles, so they scale with the user's
/// text size setting. Weights follow the build plan where they differ from the system default.
///
/// Numbers that change in place (timer, reps, weight) add `.monospacedDigit()` so they don't
/// jitter, e.g. `Font.ds.headline.monospacedDigit()`.
struct DesignFonts: Sendable {
    /// 34 · bold. Screen titles.
    let largeTitle = Font.largeTitle.bold()
    /// 28 · bold. Sheet titles.
    let title = Font.title.bold()
    /// 17 · semibold. Exercise names, buttons.
    let headline = Font.headline
    /// 17 · regular. Rows, notes.
    let body = Font.body
    /// 15 · regular. Row subtitles.
    let subheadline = Font.subheadline
    /// 13 · semibold. Section headers, set times.
    let footnote = Font.footnote.weight(.semibold)
    /// 11 · semibold. Tab labels.
    let caption = Font.caption2.weight(.semibold)

    /// Every style with its token name, for the design catalog.
    var all: [(name: String, font: Font)] {
        [
            ("largeTitle", largeTitle), ("title", title), ("headline", headline), ("body", body),
            ("subheadline", subheadline), ("footnote", footnote), ("caption", caption),
        ]
    }
}

extension Font {
    /// The design system's text styles.
    static let ds = DesignFonts()
}
