import Foundation
import SwiftData
import Testing

@testable import Habits

@MainActor
struct GymSearchTests {
    let context: ModelContext

    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
    }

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

    // MARK: - History

    private let inclinePress = ExerciseDef(movement: "Chest press", variant: "Incline machine")
    private let squat = ExerciseDef(movement: "Squat")

    private func makeSession(title: String, exercises: [ExerciseDef?]) -> Session {
        let session = Session(title: title)
        context.insert(session)
        for (order, exercise) in exercises.enumerated() {
            let group = SessionGroup(title: "Group \(order)", order: order)
            session.groups.append(group)
            group.exercises.append(SessionExercise(exerciseDef: exercise, goalSets: 3, goalReps: 8, order: 0))
        }
        return session
    }

    @Test(arguments: ["push", "incline", "CHEST PRESS", "squat"])
    func findsSessionsByTitleMovementAndVariant(typed: String) throws {
        let session = makeSession(title: "Push day", exercises: [inclinePress, squat])
        #expect(try #require(GymSearch(typed)).matches(session))
    }

    @Test func skipsSessionsWithoutAMatch() throws {
        // nil: an exercise that was deleted from the library.
        let session = makeSession(title: "Push day", exercises: [inclinePress, squat, nil])
        #expect(try !#require(GymSearch("curl")).matches(session))
        // The words are in two different exercises.
        #expect(try !#require(GymSearch("incline squat")).matches(session))
    }

    // MARK: - Library

    @Test(arguments: [("push", true), ("incline", true), ("chest", true), ("curl", false)])
    func findsTemplatesByTitleMovementAndVariant(typed: String, expected: Bool) throws {
        let template = WorkoutTemplate(title: "Push day")
        context.insert(template)
        let group = TemplateGroup(title: "Main", order: 0)
        template.groups.append(group)
        group.exercises.append(
            TemplateExercise(exerciseDef: inclinePress, goalSets: 3, goalReps: 8, order: 0))
        #expect(try #require(GymSearch(typed)).matches(template) == expected)
    }

    @Test func knowsAWholeNameFromAPartOfIt() throws {
        let hammer = ExerciseDef(movement: "Curl", variant: "Hammer")
        #expect(try #require(GymSearch("curl – hammer")).isName(of: hammer))
        #expect(try #require(GymSearch("Curl (Hammer)")).isName(of: hammer))
        #expect(try !#require(GymSearch("Curl")).isName(of: hammer))
        #expect(try #require(GymSearch("curl")).isName(of: ExerciseDef(movement: "Curl")))
    }
}
