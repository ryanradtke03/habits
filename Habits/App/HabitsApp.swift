import SwiftData
import SwiftUI

@main
struct HabitsApp: App {
    /// Created once for the life of the app.
    let modelContainer: ModelContainer
    /// Views read and write gym data through this, never through the context directly.
    @State private var gymStore: GymStore

    init() {
        let container: ModelContainer
        do {
            #if DEBUG
                if let url = DebugFlags.testStoreURL {
                    container = try AppModelContainer.onDisk(at: url)
                } else {
                    container = try DebugFlags.inMemoryStore ? AppModelContainer.inMemory() : AppModelContainer.onDisk()
                }
            #else
                container = try AppModelContainer.onDisk()
            #endif
        } catch {
            // A store that cannot open means the data is unreadable; crashing beats silently losing it.
            fatalError("Could not open the data store: \(error)")
        }
        modelContainer = container
        let store = GymStore(context: container.mainContext)
        _gymStore = State(initialValue: store)
        GymStore.forIntents = store

        #if DEBUG
            let showsLiveActivity = !DebugFlags.inMemoryStore && DebugFlags.testStoreURL == nil
        #else
            let showsLiveActivity = true
        #endif
        if showsLiveActivity {
            // Also ends an activity left from a workout that finished while the app was closed.
            store.liveActivity = WorkoutActivityController(client: ActivityKitWorkoutClient())
            store.syncLiveActivity()
        }

        #if DEBUG
            if DebugFlags.disableAnimations { UIView.setAnimationsEnabled(false) }
            if DebugFlags.resetSettings {
                for key in [
                    AppSettings.weightStepKey, AppSettings.weekStartKey, AppSettings.hapticsKey,
                    AppSettings.lastBackupKey, LibrarySection.storageKey,
                ] {
                    UserDefaults.standard.removeObject(forKey: key)
                }
            }
            // Debug only, only when switched on, and only into an empty store.
            if DebugFlags.seedSampleData {
                do {
                    try store.seedSampleDataIfEmpty()
                } catch {
                    print("Sample data seeding failed: \(error)")
                }
            }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(gymStore)
        }
        .modelContainer(modelContainer)
    }
}
