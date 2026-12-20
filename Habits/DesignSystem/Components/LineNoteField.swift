import SwiftUI

/// A short note typed in place: it wraps to fit, but Return finishes it instead of starting a new
/// line. For notes on a set, an exercise or a group. `NoteField` is the one for longer notes.
struct LineNoteField: View {
    private let label: String
    private let prompt: String
    @Binding private var text: String
    private let startsFocused: Bool
    private let onDone: () -> Void

    @FocusState private var isFocused: Bool

    /// - Parameters:
    ///   - label: What the note is for, e.g. "Note for set 2". Read by VoiceOver.
    ///   - prompt: Shown while it is empty.
    ///   - text: The note.
    ///   - startsFocused: Put the cursor in it as soon as it appears.
    ///   - onDone: Runs when Return is tapped or the cursor leaves it.
    init(
        _ label: String, prompt: String = "Add a note", text: Binding<String>, startsFocused: Bool = false,
        onDone: @escaping () -> Void = {}
    ) {
        self.label = label
        self.prompt = prompt
        self._text = text
        self.startsFocused = startsFocused
        self.onDone = onDone
    }

    var body: some View {
        // Vertical so a long note wraps. A typed line break means Return.
        TextField(label, text: $text, prompt: Text(prompt).foregroundStyle(Color.ds.textSecondary), axis: .vertical)
            .focused($isFocused)
            .submitLabel(.done)
            .font(Font.ds.body)
            .foregroundStyle(Color.ds.text)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
            .background(Color.ds.fillStrong, in: .rect(cornerRadius: Radius.control))
            .contentShape(.rect)
            .onTapGesture { isFocused = true }
            .accessibilityLabel(label)
            // Not in `onAppear`: a field that appears and takes the focus in the same update often
            // doesn't get it.
            .task { if startsFocused { isFocused = true } }
            .onChange(of: text) {
                guard text.contains(where: \.isNewline) else { return }
                text.removeAll(where: \.isNewline)
                isFocused = false
            }
            .onChange(of: isFocused) {
                if !isFocused { onDone() }
            }
    }
}

#Preview {
    @Previewable @State var empty = ""
    @Previewable @State var filled = "Paused at the bottom, slow on the way down."

    VStack(spacing: Spacing.lg) {
        LineNoteField("Note", text: $empty)
        LineNoteField("Note", text: $filled)
        LineNoteField("Note", text: $filled)
            .dynamicTypeSize(.accessibility5)
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
