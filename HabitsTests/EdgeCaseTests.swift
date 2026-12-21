import Foundation
import SwiftData
import Testing

@testable import Habits

/// History stays accurate when real life is messy (M10).
@MainActor
struct EdgeCaseTests {
    let context: ModelContext
    let store: GymStore
    let template: WorkoutTemplate
    /// Sunday, December 13, 2026, 11:40 PM UTC.
    let lateStart = Date(timeIntervalSince1970: 1_797_205_200)
    /// Thursday, December 17, 2026, noon UTC.
    let now = Date(timeIntervalSince1970: 1_797_508_800)

    init() throws {
        context = ModelContext(try AppModelContainer.inMemory())
        store = GymStore(context: context)
        template = WorkoutTemplate(title: "PUSH")
        context.insert(template)
        let group = TemplateGroup(title: "CHEST", note: "Slow", order: 0)
        template.groups = [group]
        group.exercises = [
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Bench Press"), goalSets: 4, goalReps: 8, goalWeight: 185, order: 0),
            TemplateExercise(
                exerciseDef: ExerciseDef(movement: "Dips"), goalSets: 3, goalReps: 10, isBodyweight: true, order: 1),
        ]
        try store.save()
    }

    private func calendar(firstWeekday: Int = 1, timeZone: TimeZone = .gmt) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.timeZone = timeZone
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    private func bench(_ session: Session) throws -> SessionExercise {
        try #require(session.orderedGroups.first?.orderedExercises.first)
    }

    // MARK: 10.1a

    @Test func aWorkoutIsAbandonedAfter8HoursWithNoNewSet() throws {
        let session = try store.startSession(from: template, at: now)
        #expect(!session.isAbandoned(now: now.addingTimeInterval(8 * 3600 - 1)))
        #expect(session.isAbandoned(now: now.addingTimeInterval(8 * 3600)))

        try store.logSet(on: try bench(session), reps: 8, weight: 185, at: now.addingTimeInterval(3600))
        #expect(!session.isAbandoned(now: now.addingTimeInterval(8 * 3600)))
        #expect(session.isAbandoned(now: now.addingTimeInterval(9 * 3600)))

        try store.finish(session, at: now.addingTimeInterval(9 * 3600))
        #expect(!session.isAbandoned(now: now.addingTimeInterval(20 * 3600)))
    }

    @Test func keepGoingStopsAskingUntilTheAppOpensAgain() throws {
        let session = try store.startSession(from: template, at: now)
        let later = now.addingTimeInterval(9 * 3600)
        #expect(try store.abandonedSession(now: later) == session)
        store.keepGoing(with: session)
        #expect(try store.abandonedSession(now: later) == nil)
        #expect(try GymStore(context: context).abandonedSession(now: later) == session)
    }

    @Test func discardIsOnlyForAWorkoutWithNoSets() throws {
        let session = try store.startSession(from: template, at: now)
        try store.logSet(on: try bench(session), reps: 8, weight: 185, at: now)
        #expect(throws: GymStoreError.workoutHasSets) { try store.discard(session) }
        #expect(AbandonedWorkoutPrompt.message(for: session).contains("has had no new set for 8 hours"))

        try store.finish(session)
        let empty = try store.startSession(from: template, at: now)
        #expect(AbandonedWorkoutPrompt.message(for: empty).contains("has no sets"))
        try store.discard(empty)
        #expect(try store.session(id: empty.uuid) == nil)
    }

    // MARK: 10.1b

    @Test func finishingAnAbandonedWorkoutEndsItAtTheLastSet() throws {
        let session = try store.startSession(from: template, at: now)
        let lastSet = now.addingTimeInterval(50 * 60)
        try store.logSet(on: try bench(session), reps: 8, weight: 185, at: now.addingTimeInterval(5 * 60))
        try store.logSet(on: try bench(session), reps: 8, weight: 185, at: lastSet)

        try store.finishAbandoned(session)

        #expect(session.status == .finished)
        #expect(session.finishedAt == lastSet)
        #expect(SessionHistory.duration(of: session) == "50m")
    }

    @Test func anAbandonedWorkoutWithNoSetsEndsWhenItStarted() throws {
        let session = try store.startSession(from: template, at: now)
        try store.finishAbandoned(session)
        #expect(session.finishedAt == now)
    }

    // MARK: 10.2

    @Test func aWorkoutPastMidnightBelongsToTheDayItStartedAndShowsBothDates() throws {
        let session = try store.startSession(from: template, at: lateStart)
        try store.finish(session, at: lateStart.addingTimeInterval(72 * 60))

        #expect(SessionHistory.duration(of: session) == "1h 12m")
        let range = SessionHistory.timeRange(
            from: lateStart, to: session.finishedAt, calendar: calendar(), locale: Locale(identifier: "en_US"))
        #expect(range.replacingOccurrences(of: "\u{202F}", with: " ") == "Dec 13, 11:40 PM – Dec 14, 12:52 AM")
        let sameDay = SessionHistory.timeRange(
            from: now, to: now.addingTimeInterval(3600), calendar: calendar(), locale: Locale(identifier: "en_US"))
        #expect(sameDay.replacingOccurrences(of: "\u{202F}", with: " ") == "12:00 PM – 1:00 PM")
        let sections = SessionHistory.sections(for: [session], now: now, calendar: calendar(firstWeekday: 1))
        #expect(sections.map(\.title) == ["This Week"])
    }

    // MARK: 10.3

    @Test func weeksFollowTheWeekStartSetting() throws {
        // Started late Sunday, finished early Monday: the week it started in.
        let session = Session(
            title: "PUSH", createdAt: lateStart, finishedAt: lateStart.addingTimeInterval(4320), status: .finished)
        let sunday = WeekStart.sunday.calendar(calendar(firstWeekday: 2))
        let monday = WeekStart.monday.calendar(calendar(firstWeekday: 1))
        #expect(SessionHistory.sections(for: [session], now: now, calendar: sunday).map(\.title) == ["This Week"])
        #expect(SessionHistory.sections(for: [session], now: now, calendar: monday).map(\.title) == ["Last Week"])
    }

    @Test func datesAreShownInThePhonesTimeZone() throws {
        // Monday 3 AM in UTC is still Sunday evening in California.
        let instant = lateStart.addingTimeInterval(3 * 3600 + 20 * 60)
        let session = Session(title: "PUSH", createdAt: instant, status: .finished)
        let utc = calendar(firstWeekday: 2)
        let california = calendar(firstWeekday: 2, timeZone: try #require(TimeZone(identifier: "America/Los_Angeles")))
        #expect(SessionHistory.sections(for: [session], now: now, calendar: utc).map(\.title) == ["This Week"])
        #expect(SessionHistory.sections(for: [session], now: now, calendar: california).map(\.title) == ["Last Week"])
    }

    // MARK: 10.4a

    @Test func deletingTheTemplateLeavesItsWorkoutsAsTheyWere() throws {
        let session = try store.startSession(from: template, at: now)
        try store.logSet(on: try bench(session), reps: 8, weight: 185, at: now)
        try store.finish(session, at: now.addingTimeInterval(3600))
        let before = SessionDetail(session)

        try store.delete(template)

        #expect(session.template == nil)
        #expect(SessionDetail(session) == before)
        #expect(before.title == "PUSH")
        #expect(before.groups.map(\.title) == ["CHEST"])
        #expect(before.groups[0].exercises.map(\.name) == ["Bench Press", "Dips"])
    }

    // MARK: 10.4b

    @Test func aPastWorkoutSavesAsANewTemplateWithItsStructureAndGoals() throws {
        let session = try store.startSession(from: template, at: now)
        try store.addExercise(
            ExerciseDef(movement: "Cable Fly"), goal: .init(sets: 3, reps: 12, weight: 30), toNewGroup: "FLY",
            in: session)
        try store.finish(session)

        let draft = TemplateDraft(templateFrom: session, existingTitles: try store.templateTitles())
        #expect(draft.title == "PUSH 2")
        #expect(draft.groups.allSatisfy { $0.source == nil && $0.exercises.allSatisfy { $0.source == nil } })
        let copy = try store.createTemplate(from: draft)

        #expect(copy.orderedGroups.map(\.title) == ["CHEST", "FLY"])
        let goals = copy.orderedGroups.flatMap(\.orderedExercises).map {
            "\($0.exerciseDef?.movement ?? "") \($0.goalSets)×\($0.goalReps) \($0.goalWeight ?? 0) \($0.isBodyweight)"
        }
        #expect(goals == ["Bench Press 4×8 185.0 false", "Dips 3×10 0.0 true", "Cable Fly 3×12 30.0 false"])
        #expect(template.orderedGroups.count == 1)
    }

    @Test func unusedTitleNumbersATakenTitle() {
        #expect(TemplateDraft.unusedTitle("LEGS", existingTitles: ["PUSH"]) == "LEGS")
        #expect(TemplateDraft.unusedTitle("LEGS", existingTitles: ["legs", "LEGS 2"]) == "LEGS 3")
    }

    // MARK: 10.5

    @Test func aSecondWorkoutCantStartWhileOneIsInProgress() throws {
        try store.startSession(from: template, at: now)
        #expect(throws: GymStoreError.workoutInProgress) { try store.startSession(from: template) }
    }
}
