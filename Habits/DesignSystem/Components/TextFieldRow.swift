import SwiftUI

/// A text field as a row of a `GroupedSection`, at least 44 pt tall. One line, unless its axis is
/// vertical: then it grows with its text.
struct TextFieldRow: View {
    private let label: String
    private let prompt: String
    private let axis: Axis
    @Binding private var text: String
    @FocusState private var isFocused: Bool

    /// - Parameters:
    ///   - label: What the field is for, e.g. "Template title". Read by VoiceOver; on screen, the
    ///     section's header says it.
    ///   - prompt: An example shown while the field is empty.
    ///   - text: The text to edit.
    ///   - axis: `.vertical` for longer text, such as a note.
    init(_ label: String, prompt: String, text: Binding<String>, axis: Axis = .horizontal) {
        self.label = label
        self.prompt = prompt
        self._text = text
        self.axis = axis
    }

    var body: some View {
        TextField(label, text: $text, prompt: Text(prompt).foregroundStyle(Color.ds.textSecondary), axis: axis)
            .focused($isFocused)
            .font(Font.ds.body)
            .foregroundStyle(Color.ds.text)
            .accessibilityLabel(label)
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
            // The field itself is only as tall as its text.
            .contentShape(.rect)
            .onTapGesture { isFocused = true }
    }
}

#Preview {
    @Previewable @State var empty = ""
    @Previewable @State var filled = "CHEST and TRI"

    VStack(spacing: Spacing.section) {
        GroupedSection("Title") { TextFieldRow("Title", prompt: "Push day", text: $empty) }
        GroupedSection("Title") { TextFieldRow("Title", prompt: "Push day", text: $filled) }
            .dynamicTypeSize(.accessibility5)
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ds.bg)
    .preferredColorScheme(.dark)
}
