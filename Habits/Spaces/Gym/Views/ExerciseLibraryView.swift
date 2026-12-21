import SwiftData
import SwiftUI

/// The Library's Exercises list: possible duplicates first, then every exercise A–Z by movement
/// with its variants under it, how often each was done and when last.
struct ExerciseLibraryView: View {
    /// Shows only the exercises this finds, if there is a search.
    var search: GymSearch?

    @Environment(GymStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var sheet: ExerciseSheet?
    @State private var swipedRow: ExerciseDef?
    /// The exercise a swipe tried to delete while it is in use.
    @State private var inUse: ExerciseDef?
    @State private var deleteFailed = false

    var body: some View {
        let exercises = (try? store.allExercises()) ?? []

        list(of: exercises, isSearch: false)
            .drivesLargeTitle()
            .searchResults(for: search) { search in
                let found = exercises.filter(search.matches)
                if found.isEmpty {
                    NoSearchResults(search: search)
                } else {
                    list(of: found, isSearch: true)
                }
            }
            .sheet(item: $sheet) { sheet in
                switch sheet {
                case .newExercise:
                    SheetScaffold("New exercise") {
                        CreateExerciseView(movement: "") { _ in self.sheet = nil }
                    }
                case .edit(let exercise):
                    ExerciseEditorSheet(exercise: exercise)
                case .merge(let merging, let choices):
                    MergeExercisesSheet(merging: merging, choices: choices)
                }
            }
            .alert(
                "Can't delete \(inUse?.listName ?? "")",
                isPresented: Binding(get: { inUse != nil }, set: { if !$0 { inUse = nil } }),
                presenting: inUse
            ) { exercise in
                Button("Merge…") { sheet = .merge([exercise], choices: exercises.filter { $0 != exercise }) }
                Button("OK", role: .cancel) {}
            } message: { exercise in
                Text("\(ExerciseUsage(exercise).inUseText). Merge it into another exercise instead.")
            }
            .alert("Couldn't delete the exercise", isPresented: $deleteFailed) {
            } message: {
                Text("It is still in your Library. Try again.")
            }
            .accessibilityIdentifier("exercise-library")
    }

    private func list(of exercises: [ExerciseDef], isSearch: Bool) -> some View {
        ScrollView {
            VStack(spacing: Spacing.section) {
                if !isSearch {
                    LibrarySwitch()
                    GroupedSection {
                        ListRow("New exercise", icon: "plus") { sheet = .newExercise }
                    }
                    duplicates(in: exercises)
                }
                if exercises.isEmpty {
                    EmptyState(
                        "No exercises yet", systemImage: "dumbbell",
                        message: "Add one here, or while building a template.")
                }
                ForEach(ExerciseLibrary.sections(for: exercises)) { section in
                    GroupedSection(section.movement) {
                        ForEach(section.exercises) { exercise in
                            row(exercise)
                        }
                    }
                }
            }
            .padding(Spacing.lg)
        }
        .onScrollPhaseChange { _, phase in
            guard phase == .interacting, swipedRow != nil else { return }
            withMotion(.quick, reduceMotion: reduceMotion) { swipedRow = nil }
        }
    }

    @ViewBuilder
    private func duplicates(in exercises: [ExerciseDef]) -> some View {
        let groups = ExerciseLibrary.possibleDuplicates(in: exercises)
        if !groups.isEmpty {
            GroupedSection("Possible duplicates", footer: "Names that differ only in case, spaces or punctuation.") {
                ForEach(groups, id: \.first?.persistentModelID) { group in
                    ListRow(
                        group.map(\.listName).joined(separator: " · "),
                        subtitle: "Merge \(group.count) exercises into one",
                        icon: "arrow.triangle.merge",
                        showsChevron: true
                    ) {
                        sheet = .merge(group, choices: group)
                    }
                }
            }
            .accessibilityIdentifier("possible-duplicates")
        }
    }

    private func row(_ exercise: ExerciseDef) -> some View {
        let variant = exercise.variant ?? ""
        let usage = ExerciseUsage(exercise).summary()
        return ListRow(variant.isEmpty ? "No variant" : variant, subtitle: usage, showsChevron: true) {
            sheet = .edit(exercise)
        }
        .accessibilityLabel("\(exercise.listName), \(usage)")
        .accessibilityIdentifier(exercise.listName)
        .accessibilityAction(named: "Delete") { delete(exercise) }
        .swipeToRemove(exercise.listName, id: exercise, openRow: $swipedRow) { delete(exercise) }
    }

    /// Deletes an unused exercise at once. One in use stays, and the app says where it is used.
    private func delete(_ exercise: ExerciseDef) {
        swipedRow = nil
        guard !ExerciseUsage(exercise).isUsed else {
            inUse = exercise
            return
        }
        do {
            try withMotion(.standard, reduceMotion: reduceMotion) { try store.delete(exercise) }
        } catch {
            deleteFailed = true
        }
    }
}

/// The sheets the Exercises list opens.
enum ExerciseSheet: Identifiable {
    case newExercise
    case edit(ExerciseDef)
    /// Merge `merging` into one of `choices`.
    case merge([ExerciseDef], choices: [ExerciseDef])

    var id: String {
        switch self {
        case .newExercise: "new"
        case .edit(let exercise): "edit-\(exercise.uuid)"
        case .merge(let merging, _): "merge-" + merging.map(\.uuid.uuidString).joined()
        }
    }
}

#Preview(traits: .sampleData) {
    ExerciseLibraryView()
        .background(Color.ds.bg)
        .spaceTheme(.gym)
        .preferredColorScheme(.dark)
}
