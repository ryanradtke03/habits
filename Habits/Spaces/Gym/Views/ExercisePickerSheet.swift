import SwiftUI

/// The sheet "Add Exercise" opens: every saved exercise, most recently used first, with a search
/// field. Tapping one picks it. An exercise that isn't there yet can be created.
struct ExercisePickerSheet: View {
    let onPick: (ExerciseDef) -> Void

    @Environment(GymStore.self) private var store

    /// Read once when the sheet opens: sorting by last use looks at every past workout.
    @State private var exercises: [ExerciseDef]?
    @State private var searchText = ""
    /// The movement to start the new exercise form with, while the form is open.
    @State private var newMovement: String?
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        SheetScaffold("Add exercise") {
            ScrollView {
                if let exercises {
                    results(in: exercises)
                        .padding(Spacing.lg)
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .scrollEdgeEffectStyle(.soft, for: .vertical)
            .safeAreaBar(edge: .bottom) {
                SearchBar("Search exercises", text: $searchText, isFocused: $isSearchFocused)
                    .padding(.horizontal, Spacing.lg)
                    .padding(.bottom, Spacing.sm)
            }
            .navigationDestination(item: $newMovement) { movement in
                CreateExerciseView(movement: movement, onCreate: onPick)
            }
        }
        .onAppear {
            if exercises == nil { exercises = (try? store.exercises()) ?? [] }
        }
    }

    private func results(in exercises: [ExerciseDef]) -> some View {
        let search = GymSearch(searchText)
        let found = exercises.filter { search?.matches($0) ?? true }

        return VStack(spacing: Spacing.section) {
            if !found.isEmpty {
                GroupedSection {
                    ForEach(found) { exercise in
                        ListRow(exercise.listName, action: { onPick(exercise) })
                    }
                }
            } else if search == nil {
                EmptyState(
                    "No exercises yet",
                    systemImage: "dumbbell",
                    message: "Exercises you create will show up here.",
                    actionTitle: "Create exercise",
                    action: { create("") }
                )
            }
            // Also under results: "Curl" finds "Curl – Hammer", but may be a new exercise itself.
            if let search, !found.contains(where: search.isName) {
                GroupedSection(footer: found.isEmpty ? "No exercise matches your search." : nil) {
                    ListRow("Create ‘\(search.text)’", icon: "plus", action: { create(search.text) })
                }
            }
        }
    }

    private func create(_ movement: String) {
        // Otherwise the keyboard comes back over the bar when the form closes.
        isSearchFocused = false
        newMovement = movement
    }
}

#Preview(traits: .sampleData) {
    ExercisePickerSheet { _ in }
        .spaceTheme(.gym)
        .preferredColorScheme(.dark)
}
