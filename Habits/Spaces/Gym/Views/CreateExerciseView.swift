import SwiftUI

/// The form that adds an exercise to the library, pushed from the exercise picker.
struct CreateExerciseView: View {
    /// Runs with the saved exercise, or with the one that already had this movement and variant.
    let onCreate: (ExerciseDef) -> Void

    @Environment(GymStore.self) private var store

    @State private var movement: String
    @State private var variant = ""
    @State private var saveFailed = false
    @FocusState private var focus: Field?

    private enum Field {
        case movement
        case variant
    }

    /// - Parameter movement: What to fill in to begin with, such as the text searched for.
    init(movement: String, onCreate: @escaping (ExerciseDef) -> Void) {
        _movement = State(initialValue: movement)
        self.onCreate = onCreate
    }

    var body: some View {
        let exists = (try? store.exercise(movement: movement, variant: variant)) != nil

        ScrollView {
            VStack(spacing: Spacing.section) {
                GroupedSection("Movement") {
                    TextFieldRow("Movement", prompt: "Bench Press", text: $movement)
                        .focused($focus, equals: .movement)
                        .submitLabel(.next)
                        .onSubmit { focus = .variant }
                        .accessibilityIdentifier("exercise-movement")
                }
                GroupedSection(
                    "Variant (optional)",
                    footer: exists ? "You already have this exercise. Add uses that one." : nil
                ) {
                    TextFieldRow("Variant, optional", prompt: "Incline", text: $variant)
                        .focused($focus, equals: .variant)
                        .submitLabel(.done)
                        .accessibilityIdentifier("exercise-variant")
                }
            }
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .padding(Spacing.lg)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("New exercise")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Add", action: create)
                    .disabled(movement.trimmed.isEmpty)
            }
        }
        // The variant is what's left to fill in when the movement came from the search.
        .onAppear { focus = movement.isEmpty ? .movement : .variant }
        .alert("Couldn't save the exercise", isPresented: $saveFailed) {
        } message: {
            Text("Nothing was added. Try again.")
        }
    }

    private func create() {
        do {
            onCreate(try store.findOrCreateExercise(movement: movement, variant: variant))
        } catch {
            saveFailed = true
        }
    }
}

#Preview(traits: .sampleData) {
    NavigationStack {
        CreateExerciseView(movement: "Squat") { _ in }
    }
    .spaceTheme(.gym)
    .preferredColorScheme(.dark)
}
