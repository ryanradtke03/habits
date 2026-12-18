import SwiftUI

/// The two tabs of the Workouts home screen, in display order.
///
/// Raw values are saved in `UserDefaults`, so renaming one resets the remembered tab.
enum GymTab: String, CaseIterable, Identifiable {
    case history
    case library

    /// Where the selected tab is remembered.
    static let storageKey = "gym.selectedTab"
    /// The tab shown before the user has ever picked one.
    static let initial = GymTab.history

    var id: Self { self }

    var title: String {
        switch self {
        case .history: "History"
        case .library: "Library"
        }
    }

    /// An SF Symbol name.
    var icon: String {
        switch self {
        case .history: "clock.arrow.circlepath"
        case .library: "books.vertical.fill"
        }
    }
}
