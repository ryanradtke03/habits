import SwiftUI

/// Merges exercises into one: pick the name to keep, and every template and workout that used the
/// others uses it instead. The others are deleted; logged sets don't change.
struct MergeExercisesSheet: View {
    /// The exercises merged away, unless one of them is picked to keep.
    let merging: [ExerciseDef]
    /// The exercises that can be kept.
    let choices: [ExerciseDef]

    @Environment(GymStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var keep: ExerciseDef?
    @State private var isConfirming = false
    @State private var mergeFailed = false

    private var mergedAway: [ExerciseDef] {
        merging.filter { $0 != keep }
    }

    var body: some View {
        SheetScaffold("Merge exercises") {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    if merging.count == 1, let only = merging.first {
                        GroupedSection("Merging") {
                            ListRow(only.listName, subtitle: ExerciseUsage(only).summary())
                        }
                    }
                    GroupedSection(
                        "Keep this one",
                        footer: keep == nil
                            ? "Pick the exercise to keep."
                            : "\(ExerciseUsage(of: mergedAway).mergeImpactText). Set history is kept."
                    ) {
                        ForEach(choices) { choice in
                            ListRow(choice.listName, subtitle: ExerciseUsage(choice).summary()) {
                                keep = choice
                            } accessory: {
                                if keep == choice {
                                    Image(systemName: "checkmark")
                                        .font(Font.ds.headline)
                                        .foregroundStyle(Color.ds.primary)
                                        .accessibilityHidden(true)
                                }
                            }
                            .accessibilityAddTraits(keep == choice ? .isSelected : [])
                        }
                    }
                }
                .padding(Spacing.lg)
            }
            .background(Color.ds.bg)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Merge") { isConfirming = true }
                        .disabled(keep == nil)
                }
            }
        }
        .confirmationDialog(
            "Merge into \(keep?.listName ?? "")?", isPresented: $isConfirming, titleVisibility: .visible
        ) {
            Button("Merge", role: .destructive, action: merge)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                "\(ExerciseUsage(of: mergedAway).mergeImpactText). "
                    + "\(mergedAway.map(\.listName).joined(separator: ", ")) will be deleted. Set history is kept.")
        }
        .dsHaptic(.warning, when: isConfirming)
        .alert("Couldn't merge", isPresented: $mergeFailed) {
        } message: {
            Text("Nothing was changed. Try again.")
        }
    }

    private func merge() {
        guard let keep else { return }
        do {
            try store.merge(mergedAway, into: keep)
            dismiss()
        } catch {
            mergeFailed = true
        }
    }
}
