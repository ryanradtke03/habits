import SwiftData
import SwiftUI

@main
struct HabitsApp: App {
    /// Created once for the life of the app.
    let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try AppModelContainer.onDisk()
        } catch {
            // A store that cannot open means the data is unreadable; crashing beats silently losing it.
            fatalError("Could not open the data store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
    }
}
