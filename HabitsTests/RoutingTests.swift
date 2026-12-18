import SwiftUI
import Testing

@testable import Habits

@MainActor
struct RoutingTests {
    let registry = SpaceRegistry.standard

    @Test func routesAreValueTypesThatCompareByContent() {
        #expect(AppRoute.space(.gym) == .space(.gym))
        #expect(AppRoute.space(.gym) != .space(.food))
        #expect(Set([AppRoute.space(.gym), .space(.gym)]).count == 1)
    }

    @Test func enteringGymUsesTheGymTheme() {
        #expect(registry.theme(for: .space(.gym)) == .gym)
    }

    @Test func leavingEverySpaceRestoresTheAppDefault() {
        #expect(registry.theme(for: nil) == .appDefault)
    }

    @Test func environmentDefaultsToTheAppTheme() {
        #expect(EnvironmentValues().spaceTheme == .appDefault)
    }
}
