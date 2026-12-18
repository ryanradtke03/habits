import Foundation
import Testing

@testable import Habits

@MainActor
struct GymSearchTests {
    private func matches(_ typed: String, _ candidate: String) throws -> Bool {
        try #require(GymSearch(typed)).matches(candidate)
    }

    @Test func blankTextIsNotASearch() {
        #expect(GymSearch("") == nil)
        #expect(GymSearch("  \n") == nil)
        #expect(GymSearch(" legs ")?.text == "legs")
    }

    @Test func ignoresCaseAndAccents() throws {
        #expect(try matches("chest", "CHEST and TRI"))
        #expect(try matches("CHEST AND", "Chest and Tri"))
        #expect(try matches("elevation", "Élévation latérale"))
        #expect(try !matches("legs", "CHEST and TRI"))
    }

    @Test func wordsMatchInAnyOrderButMustAllBeThere() throws {
        #expect(try matches("incline press", "Chest press (Incline machine)"))
        #expect(try matches("bench inc", "Bench Press (Incline)"))
        #expect(try !matches("incline squat", "Chest press (Incline machine)"))
    }

    @Test func punctuationDoesNotGetInTheWay() throws {
        #expect(try matches("pull up", "Pull-up"))
        #expect(try matches("chest press – incline", "Chest press (Incline machine)"))
        #expect(try matches("🔥", "🔥 Arms"))
        #expect(try !matches("-", "LEGS"))
    }
}
