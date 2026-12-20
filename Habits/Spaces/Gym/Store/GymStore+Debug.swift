#if DEBUG
    import Foundation
    import SwiftData

    /// Developer-only data tools, used by the Debug menu. Compiled out of Release builds.
    extension GymStore {
        /// True when the store holds no templates, sessions or exercises.
        func isEmpty() throws -> Bool {
            try context.fetchCount(FetchDescriptor<WorkoutTemplate>()) == 0
                && context.fetchCount(FetchDescriptor<Session>()) == 0
                && context.fetchCount(FetchDescriptor<ExerciseDef>()) == 0
        }

        /// Deletes every Gym record. Cannot be undone.
        func deleteAllData() throws {
            try deleteEverything()
            try save()
        }

        /// Adds `SampleData`. Callers decide whether the store must be empty first.
        func insertSampleData(now: Date = .now) throws {
            try SampleData.insert(into: context, now: now, sessionCount: DebugFlags.sampleSessionCount)
            try save()
        }

        /// The launch-time seeding rule: add sample data only into an empty store.
        /// Returns true if it seeded.
        @discardableResult
        func seedSampleDataIfEmpty(now: Date = .now) throws -> Bool {
            guard try isEmpty() else { return false }
            try insertSampleData(now: now)
            return true
        }

        /// Wipes everything and, if `reseed` is true, adds sample data again.
        func resetData(reseed: Bool, now: Date = .now) throws {
            try deleteAllData()
            if reseed {
                try insertSampleData(now: now)
            }
        }
    }
#endif
