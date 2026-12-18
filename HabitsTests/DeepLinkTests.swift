import Foundation
import SwiftData
import Testing

@testable import Habits

@MainActor
struct DeepLinkTests {
    let id = UUID(uuidString: "5A3B1E00-0000-4000-8000-0000000000A1")!

    private func path(_ string: String) -> [AppRoute]? {
        DeepLink.path(for: URL(string: string)!)
    }

    @Test func sessionLinkOpensGymThenTheSession() {
        #expect(path("habits://gym/session/\(id.uuidString)") == [.space(.gym), .gymSession(id)])
    }

    @Test func linkMatchingIgnoresCase() {
        #expect(path("HABITS://Gym/Session/\(id.uuidString.lowercased())") == [.space(.gym), .gymSession(id)])
    }

    @Test(arguments: [
        "habits://gym/session/",  // missing ID
        "habits://gym/session/not-a-uuid",  // malformed ID
        "habits://gym/session",  // no ID segment
        "habits://gym/template/5A3B1E00-0000-4000-8000-0000000000A1",  // unknown kind
        "habits://food/session/5A3B1E00-0000-4000-8000-0000000000A1",  // unknown space
        "habits://gym/session/5A3B1E00-0000-4000-8000-0000000000A1/extra",  // extra segment
        "https://gym/session/5A3B1E00-0000-4000-8000-0000000000A1",  // wrong scheme
        "habits://",  // nothing at all
    ])
    func badLinksAreIgnored(_ link: String) {
        #expect(path(link) == nil)
    }

    @Test func urlForSessionRoundTrips() {
        #expect(DeepLink.path(for: DeepLink.url(forSession: id)) == [.space(.gym), .gymSession(id)])
    }

    @Test func storeFindsSessionByIDAndReturnsNilForUnknown() throws {
        let store = GymStore(context: ModelContext(try AppModelContainer.inMemory()))
        try store.insertSampleData()

        #expect(try store.session(id: SampleData.inProgressSessionID)?.status == .inProgress)
        #expect(try store.session(id: UUID()) == nil)
    }

    @Test func sessionRouteUsesGymTheme() {
        #expect(SpaceRegistry.standard.theme(for: .gymSession(id)) == .gym)
    }
}
