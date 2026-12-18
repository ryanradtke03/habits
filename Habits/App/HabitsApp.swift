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
            container = try AppModelContainer.onDisk()
        } catch {
            // A store that cannot open means the data is unreadable; crashing beats silently losing it.
            fatalError("Could not open the data store: \(error)")
        }
        modelContainer = container
        _gymStore = State(initialValue: GymStore(context: container.mainContext))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(gymStore)
        }
        .modelContainer(modelContainer)
    }
}
