import SwiftUI
import Testing

@testable import Habits

@MainActor
struct GlassTests {
    @Test func plainGlassFallsBackToSurface() {
        #expect(GlassFallback.color(tinted: false, theme: .gym) == Color.ds.surface)
    }

    @Test func tintedGlassFallsBackToTheSpacePrimary() {
        #expect(GlassFallback.color(tinted: true, theme: .gym) == SpaceTheme.gym.primary)
        #expect(GlassFallback.color(tinted: true, theme: .food) == SpaceTheme.food.primary)
    }
}
