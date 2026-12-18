import SwiftUI

/// A text field for a note: grows with its text, at least 44 pt tall.
struct NoteField: View {
    private let label: String
    @Binding private var text: String

    /// - Parameters:
    ///   - label: What the note is for, e.g. "Workout note". Read by VoiceOver; on screen, what
    ///     is around the field says it.
    ///   - text: The note to edit.
    init(_ label: String, text: Binding<String>) {
        self.label = label
        self._text = text
    }

    var body: some View {
        TextField(
            label,
            text: $text,
            prompt: Text("Add a note").foregroundStyle(Color.ds.textSecondary),
            axis: .vertical
        )
        .font(Font.ds.body)
        .foregroundStyle(Color.ds.text)
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
        .background(Color.ds.fillStrong, in: .rect(cornerRadius: Radius.control))
        .accessibilityLabel(label)
    }
}

#Preview {
    @Previewable @State var empty = ""
    @Previewable @State var filled = "Elbows in, slow on the way down. Last set was a grind."

    VStack(spacing: Spacing.lg) {
        NoteField("Workout note", text: $empty)
        NoteField("Workout note", text: $filled)
        NoteField("Workout note", text: $filled)
            .dynamicTypeSize(.accessibility5)
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
