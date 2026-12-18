import SwiftUI
import Testing

@testable import Habits

@MainActor
struct PaletteTests {
    private func environment(theme: SpaceTheme? = nil) -> EnvironmentValues {
        var environment = EnvironmentValues()
        environment.colorScheme = .dark
        environment.spaceTheme = theme ?? .gym
        return environment
    }

    /// Checks a color's sRGB bytes and opacity, within rounding.
    private func expect(
        _ color: Color, hex: UInt32, opacity: Double = 1, sourceLocation: SourceLocation = #_sourceLocation
    ) {
        let resolved = color.resolve(in: environment())
        let expected = [(hex >> 16) & 0xFF, (hex >> 8) & 0xFF, hex & 0xFF].map { Double($0) / 255 }
        let actual = [resolved.red, resolved.green, resolved.blue].map(Double.init)
        for (got, want) in zip(actual, expected) {
            #expect(abs(got - want) < 0.003, "channel \(got) != \(want)", sourceLocation: sourceLocation)
        }
        #expect(abs(Double(resolved.opacity) - opacity) < 0.003, sourceLocation: sourceLocation)
    }

    @Test func baseColorsComeFromTheAssetCatalog() {
        expect(Color.ds.bg, hex: 0x05070A)
        expect(Color.ds.surface, hex: 0x0D141B)
        expect(Color.ds.text, hex: 0xE6FBFF)
        expect(SpaceTheme.gym.primary, hex: 0x00E5FF)
        expect(SpaceTheme.gym.accent, hex: 0xFF9E2C)
    }

    @Test func neutralsAreDerivedFromText() {
        expect(Color.ds.textSecondary, hex: 0xE6FBFF, opacity: 0.6)
        expect(Color.ds.separator, hex: 0xE6FBFF, opacity: 0.12)
        expect(Color.ds.fill, hex: 0xE6FBFF, opacity: 0.06)
        expect(Color.ds.fillStrong, hex: 0xE6FBFF, opacity: 0.10)
    }

    @Test func spaceColorsAreDerivedFromTheGymTheme() {
        let gym = environment()
        expect(Color.ds.primary.resolve(in: gym), hex: 0x00E5FF)
        expect(Color.ds.accent.resolve(in: gym), hex: 0xFF9E2C)
        expect(Color.ds.primaryFill.resolve(in: gym), hex: 0x00E5FF, opacity: 0.14)
        expect(Color.ds.accentFill.resolve(in: gym), hex: 0xFF9E2C, opacity: 0.18)
    }

    @Test func spaceColorsFollowTheActiveTheme() {
        let food = environment(theme: .food)
        #expect(Color.ds.primary.resolve(in: food) == SpaceTheme.food.primary)
        #expect(Color.ds.accent.resolve(in: food) == SpaceTheme.food.accent)
        #expect(Color.ds.primary.resolve(in: environment()) == SpaceTheme.gym.primary)
    }

    @Test func appDefaultIsGym() {
        #expect(SpaceTheme.appDefault == .gym)
    }
}
