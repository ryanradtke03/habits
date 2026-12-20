import SwiftUI

/// A note on a group or exercise during a workout: its text, which a tap opens for changes, or a
/// button to add one. Every change saves as it is typed.
struct EditableNote: View {
    /// What the note is for, e.g. "Note for Bench Press".
    let label: String
    /// The button shown while there is no note, e.g. "Add exercise note". Nil for none: then the
    /// screen opens it some other way.
    let addTitle: String?
    let note: String
    @Binding var isEditing: Bool
    let onSave: (String) -> Void

    /// What is typed, which keeps its spaces until it is saved.
    @State private var typed = ""

    var body: some View {
        if isEditing {
            LineNoteField(label, text: $typed, startsFocused: true) { isEditing = false }
                .onAppear { typed = note }
                .onChange(of: typed) { onSave(typed) }
        } else if !note.isEmpty {
            Button {
                isEditing = true
            } label: {
                Text(note)
                    .font(Font.ds.subheadline)
                    .foregroundStyle(Color.ds.text)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
                    .contentShape(.rect)
            }
            .buttonStyle(DSPressButtonStyle())
            .accessibilityLabel("\(label), \(note)")
            .accessibilityHint("Double-tap to change it")
        } else if let addTitle {
            Button {
                isEditing = true
            } label: {
                HStack(spacing: Spacing.sm) {
                    Image(systemName: "square.and.pencil")
                        .accessibilityHidden(true)
                    Text(addTitle)
                }
                .font(Font.ds.subheadline)
                .foregroundStyle(Color.ds.primary)
                .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(DSPressButtonStyle())
        }
    }
}
