import Foundation
import SwiftData

/// Builds the app's SwiftData containers.
///
/// The app creates one on-disk container at launch (`HabitsApp`). Previews and tests use
/// `inMemory()`, which starts empty and disappears when the process ends.
enum AppModelContainer {
    static var schema: Schema {
        Schema(versionedSchema: GymSchemaV3.self)
    }

    /// The on-disk store used by the running app. Tests pass `url` to use a store of their own.
    static func onDisk(at url: URL? = nil) throws -> ModelContainer {
        try ModelContainer(
            for: schema,
            migrationPlan: GymMigrationPlan.self,
            configurations: url.map { ModelConfiguration(schema: schema, url: $0) }
                ?? ModelConfiguration(schema: schema)
        )
    }

    /// A fresh, empty store kept only in memory, for previews and tests.
    static func inMemory() throws -> ModelContainer {
        try ModelContainer(
            for: schema,
            migrationPlan: GymMigrationPlan.self,
            configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        )
    }
}
