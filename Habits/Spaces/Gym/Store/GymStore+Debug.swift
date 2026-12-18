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
        ///
        /// Deletes object by object: SwiftData's batch `delete(model:)` refuses rows whose
        /// inverse relationships need nullifying (Core Data error 134050).
        func deleteAllData() throws {
            try deleteAll(SetEntry.self)
            try deleteAll(SessionExercise.self)
            try deleteAll(SessionGroup.self)
            try deleteAll(Session.self)
            try deleteAll(TemplateExercise.self)
            try deleteAll(TemplateGroup.self)
            try deleteAll(WorkoutTemplate.self)
            try deleteAll(ExerciseDef.self)
            try save()
        }

        private func deleteAll<Model: PersistentModel>(_: Model.Type) throws {
            for model in try context.fetch(FetchDescriptor<Model>()) {
                context.delete(model)
            }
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
