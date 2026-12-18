import SwiftUI

/// The sheet "Add Exercise" opens: every saved exercise, most recently used first, with a search
/// field. Tapping one picks it.
struct ExercisePickerSheet: View {
    let onPick: (ExerciseDef) -> Void

    @Environment(GymStore.self) private var store

    /// Read once when the sheet opens: sorting by last use looks at every past workout.
    @State private var exercises: [ExerciseDef]?
    @State private var searchText = ""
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
        }
        .onAppear {
            if exercises == nil { exercises = (try? store.exercises()) ?? [] }
        }
    }

    @ViewBuilder
    private func results(in exercises: [ExerciseDef]) -> some View {
        let search = GymSearch(searchText)
        let found = exercises.filter { search?.matches($0) ?? true }

        if !found.isEmpty {
            GroupedSection {
                ForEach(found) { exercise in
                    ListRow(exercise.listName, action: { onPick(exercise) })
                }
            }
        } else if let search {
            EmptyState(
                "No results for ‘\(search.text)’",
                systemImage: "magnifyingglass",
                message: "Try another movement or variant."
            )
        } else {
            EmptyState(
                "No exercises yet",
                systemImage: "dumbbell",
                message: "Exercises you create will show up here."
            )
        }
    }
}

#Preview(traits: .sampleData) {
    ExercisePickerSheet { _ in }
        .spaceTheme(.gym)
        .preferredColorScheme(.dark)
}
