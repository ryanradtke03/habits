import ActivityKit
import Foundation

/// I6b spike: the data a test Live Activity shows. Compiled into both the app and the widget
/// extension (the `Shared` folder belongs to both targets). Throwaway.
nonisolated struct SpikeActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var setsLogged: Int
        var lastUpdate: Date
    }

    var workoutTitle: String
    var startedAt: Date
}
