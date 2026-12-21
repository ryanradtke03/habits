import SwiftUI

/// What the Library tab shows.
enum LibrarySection: String, CaseIterable, Identifiable {
    case templates
    case exercises

    /// Remembered between launches, like the Gym tab.
    static let storageKey = "gym.librarySection"

    var id: Self { self }

    var title: String {
        switch self {
        case .templates: "Templates"
        case .exercises: "Exercises"
        }
    }
}

/// The Templates | Exercises switch at the top of the Library tab.
struct LibrarySwitch: View {
    @AppStorage(LibrarySection.storageKey) private var section = LibrarySection.templates

    var body: some View {
        Picker("Library", selection: $section) {
            ForEach(LibrarySection.allCases) { section in
                Text(section.title).tag(section)
            }
        }
        .pickerStyle(.segmented)
        .frame(minHeight: Spacing.minTapTarget)
        .accessibilityIdentifier("library-switch")
    }
}
