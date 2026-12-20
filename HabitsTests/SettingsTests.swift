import Foundation
import Testing

@testable import Habits

/// App-wide settings (8.1): defaults, bad stored values, and week starts.
@MainActor
@Suite(.serialized)
struct SettingsTests {
    private let defaults = UserDefaults.standard
    private let keys = [AppSettings.weightStepKey, AppSettings.weekStartKey, AppSettings.hapticsKey]

    private func reset() {
        keys.forEach(defaults.removeObject)
    }

    @Test func defaultsAreFivePoundsFollowPhoneAndHapticsOn() {
        reset()
        defer { reset() }
        #expect(AppSettings.weightStep == 5)
        #expect(AppSettings.weekStart == .followPhone)
        #expect(AppSettings.hapticsOn)
    }

    @Test func savedValuesAreReadBack() {
        reset()
        defer { reset() }
        defaults.set(2.5, forKey: AppSettings.weightStepKey)
        defaults.set(WeekStart.monday.rawValue, forKey: AppSettings.weekStartKey)
        defaults.set(false, forKey: AppSettings.hapticsKey)
        #expect(AppSettings.weightStep == 2.5)
        #expect(AppSettings.weekStart == .monday)
        #expect(!AppSettings.hapticsOn)
    }

    @Test func anUnknownWeightStepFallsBackToTheDefault() {
        reset()
        defer { reset() }
        defaults.set(7.0, forKey: AppSettings.weightStepKey)
        #expect(AppSettings.weightStep == AppSettings.defaultWeightStep)
    }

    @Test func weekStartSetsTheFirstWeekday() {
        var phone = Calendar(identifier: .gregorian)
        phone.firstWeekday = 2
        #expect(WeekStart.followPhone.calendar(phone).firstWeekday == 2)
        #expect(WeekStart.sunday.calendar(phone).firstWeekday == 1)
        #expect(WeekStart.monday.calendar(phone).firstWeekday == 2)
        phone.firstWeekday = 1
        #expect(WeekStart.monday.calendar(phone).firstWeekday == 2)
    }

    @Test func versionReadsTheBundle() {
        #expect(BuildInfo.version().contains("("))
    }
}
