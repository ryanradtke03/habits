import SwiftUI

/// A text field as a row of a `GroupedSection`, at least 44 pt tall. One line, unless its axis is
/// vertical: then it grows with its text.
///
/// To move the cursor here from the screen, pass its focus state as `focus`. Don't add `.focused`
/// to the row: with two focus states on one field, UI tests often wait forever for an animation.
struct TextFieldRow<Field: Hashable>: View {
    private let label: String
    private let prompt: String
    private let axis: Axis
    @Binding private var text: String
    private let focus: (state: FocusState<Field?>.Binding, field: Field)?
    /// Used when the screen doesn't pass its own.
    @FocusState private var isFocused: Bool

    /// - Parameters:
    ///   - label: What the field is for, e.g. "Template title". Read by VoiceOver; on screen, the
    ///     section's header says it.
    ///   - prompt: An example shown while the field is empty.
    ///   - text: The text to edit.
    ///   - axis: `.vertical` for longer text, such as a note.
    ///   - focus: The screen's focus state.
    ///   - field: This field's value in it.
    init(
        _ label: String, prompt: String, text: Binding<String>, axis: Axis = .horizontal,
        focus: FocusState<Field?>.Binding, equals field: Field
    ) {
        self.init(label: label, prompt: prompt, text: text, axis: axis, focus: (focus, field))
    }

    private init(
        label: String, prompt: String, text: Binding<String>, axis: Axis,
        focus: (state: FocusState<Field?>.Binding, field: Field)?
    ) {
        self.label = label
        self.prompt = prompt
        self._text = text
        self.axis = axis
        self.focus = focus
    }

    var body: some View {
        field
            .font(Font.ds.body)
            .foregroundStyle(Color.ds.text)
            .accessibilityLabel(label)
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
            // The field itself is only as tall as its text.
            .contentShape(.rect)
            .onTapGesture {
                if let focus { focus.state.wrappedValue = focus.field } else { isFocused = true }
            }
    }

    @ViewBuilder
    private var field: some View {
        let field = TextField(
            label, text: $text, prompt: Text(prompt).foregroundStyle(Color.ds.textSecondary), axis: axis)
        if let focus {
            field.focused(focus.state, equals: focus.field)
        } else {
            field.focused($isFocused)
        }
    }
}

extension TextFieldRow where Field == Never {
    /// A row whose focus the screen doesn't need to know about.
    init(_ label: String, prompt: String, text: Binding<String>, axis: Axis = .horizontal) {
        self.init(label: label, prompt: prompt, text: text, axis: axis, focus: nil)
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
