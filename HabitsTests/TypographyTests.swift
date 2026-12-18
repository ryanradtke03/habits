import SwiftUI
import Testing

@testable import Habits

@MainActor
struct TypographyTests {
    /// The rendered height of one line of text in `font` at a Dynamic Type size.
    private func lineHeight(_ font: Font, at size: DynamicTypeSize) -> CGFloat {
        let renderer = ImageRenderer(
            content: Text("Ag 123").font(font).fixedSize().environment(\.dynamicTypeSize, size)
        )
        return renderer.uiImage?.size.height ?? 0
    }

    nonisolated private static let styleNames = [
        "largeTitle", "title", "headline", "body", "subheadline", "footnote", "caption",
    ]

    @Test func exposesSevenStyles() {
        #expect(Font.ds.all.map(\.name) == Self.styleNames)
    }

    @Test func weightsFollowThePlan() {
        #expect(Font.ds.largeTitle == .largeTitle.bold())
        #expect(Font.ds.title == .title.bold())
        #expect(Font.ds.footnote == .footnote.weight(.semibold))
        #expect(Font.ds.caption == .caption2.weight(.semibold))
    }

    @Test(arguments: styleNames)
    func scalesFromSmallestToLargestDynamicTypeSize(name: String) throws {
        let font = try #require(Font.ds.all.first { $0.name == name }?.font)
        let small = lineHeight(font, at: .xSmall)
        let large = lineHeight(font, at: .large)
        let largest = lineHeight(font, at: .accessibility5)
        // Small styles such as caption2 bottom out at the default size, so they may not shrink.
        #expect(small > 0)
        #expect(small <= large)
        #expect(large < largest)
    }
}
