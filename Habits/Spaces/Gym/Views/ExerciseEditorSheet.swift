import SwiftUI

/// Renames an exercise in the library. Templates and past workouts point at it, so they all show
/// the new name. A name another exercise already has offers to merge the two instead.
struct ExerciseEditorSheet: View {
    let exercise: ExerciseDef

    @Environment(GymStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var movement: String
    @State private var variant: String
    /// The exercise that already has the new name, while the app offers to merge into it.
    @State private var match: ExerciseDef?
    @State private var saveFailed = false
    @FocusState private var focus: Field?

    private enum Field {
        case movement
        case variant
    }

    init(exercise: ExerciseDef) {
        self.exercise = exercise
        _movement = State(initialValue: exercise.movement)
        _variant = State(initialValue: exercise.variant ?? "")
    }

    private var hasChanges: Bool {
        movement.trimmed != exercise.movement || variant.trimmed != (exercise.variant ?? "")
    }

    var body: some View {
        let usage = ExerciseUsage(exercise)

        SheetScaffold("Edit exercise", hasChanges: hasChanges) {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    GroupedSection("Movement") {
                        TextFieldRow(
                            "Movement", prompt: "Bench Press", text: $movement, focus: $focus, equals: .movement
                        )
                        .submitLabel(.next)
                        .onSubmit { focus = .variant }
                        .accessibilityIdentifier("exercise-movement")
                    }
                    GroupedSection(
                        "Variant (optional)",
                        footer: "Every template and past workout with this exercise shows the new name."
                    ) {
                        TextFieldRow(
                            "Variant, optional", prompt: "Incline", text: $variant, focus: $focus, equals: .variant
                        )
                        .submitLabel(.done)
                        .accessibilityIdentifier("exercise-variant")
                    }
                    GroupedSection("Used") {
                        ListRow("Workouts", value: "\(usage.sessions)")
                        ListRow("Templates", value: "\(usage.templates)")
                        if let lastUsedAt = usage.lastUsedAt {
                            ListRow("Last done", value: lastUsedAt.formatted(date: .abbreviated, time: .omitted))
                        }
                    }
                }
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .padding(Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.ds.bg)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(movement.trimmed.isEmpty)
                }
            }
        }
        .alert(
            "Merge with \(match?.listName ?? "")?",
            isPresented: Binding(get: { match != nil }, set: { if !$0 { match = nil } }),
            presenting: match
        ) { match in
            Button("Merge") { merge(into: match) }
            Button("Cancel", role: .cancel) {}
        } message: { match in
            Text(
                "You already have \(match.listName). Merging keeps that one: "
                    + "\(ExerciseUsage(exercise).mergeImpactText.lowercasedFirst). Set history is kept.")
        }
        .alert("Couldn't save the exercise", isPresented: $saveFailed) {
        } message: {
            Text("Its name hasn't changed. Try again.")
        }
    }

    private func save() {
        guard hasChanges else {
            dismiss()
            return
        }
        if let existing = try? store.exercise(movement: movement, variant: variant, other: exercise) {
            match = existing
            return
        }
        do {
            try store.rename(exercise, movement: movement, variant: variant)
            dismiss()
        } catch {
            saveFailed = true
        }
    }

    private func merge(into keep: ExerciseDef) {
        do {
            try store.merge([exercise], into: keep)
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}
