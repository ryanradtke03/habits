import SwiftUI

/// A floating Liquid Glass search field with a button that clears it and one that closes the
/// search. Place it in a bottom `safeAreaBar`: it moves up with the keyboard.
///
/// Like the tab bar it replaces, its text stops growing at the first accessibility size, so it
/// leaves room for the typed words and for results above the keyboard.
///
/// With an `onCancel` it opens the keyboard when it first appears, since the user asked to search.
/// Without one it is a permanent part of the screen: no close button, and it waits for a tap.
///
/// Set `isFocused` to false before pushing a screen: otherwise the keyboard comes back, over the
/// bar, when that screen closes.
struct SearchBar: View {
    private let prompt: String
    @Binding private var text: String
    private let onCancel: (() -> Void)?

    private let isFocused: FocusState<Bool>.Binding
    /// Coming back from a pushed screen makes the bar appear again, but must not reopen the
    /// keyboard over the results.
    @State private var hasAppeared = false

    /// - Parameters:
    ///   - prompt: What can be searched, e.g. "Search History". Also what VoiceOver reads.
    ///   - text: What was typed.
    ///   - isFocused: Whether the field has the keyboard.
    ///   - onCancel: Runs when the search is closed. The caller removes the bar. Nil for a bar
    ///     that always stays.
    init(
        _ prompt: String,
        text: Binding<String>,
        isFocused: FocusState<Bool>.Binding,
        onCancel: (() -> Void)? = nil
    ) {
        self.prompt = prompt
        self._text = text
        self.isFocused = isFocused
        self.onCancel = onCancel
    }

    var body: some View {
        HStack(spacing: Spacing.sm) {
            field
            if let onCancel {
                GlassIconButton("xmark", accessibilityLabel: "Cancel search", action: onCancel)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .onAppear {
            guard onCancel != nil, !hasAppeared else { return }
            hasAppeared = true
            isFocused.wrappedValue = true
        }
    }

    private var field: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.ds.textSecondary)
                .accessibilityHidden(true)

            TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(Color.ds.textSecondary))
                .foregroundStyle(Color.ds.text)
                .focused(isFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .frame(minHeight: Spacing.minTapTarget)
                .accessibilityAddTraits(.isSearchField)
                .accessibilityIdentifier("search-field")

            if !text.isEmpty {
                Button {
                    text = ""
                    isFocused.wrappedValue = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.ds.textSecondary)
                        .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(DSPressButtonStyle())
                .accessibilityLabel("Clear search")
            }
        }
        .font(Font.ds.body)
        .padding(.leading, Spacing.lg)
        .contentShape(Radius.pill)
        .dsGlass()
    }
}

#Preview {
    @Previewable @State var empty = ""
    @Previewable @State var filled = "incline"
    @Previewable @FocusState var focused: Bool

    VStack(spacing: Spacing.section) {
        SearchBar("Search History", text: $empty, isFocused: $focused) {}
        SearchBar("Search History", text: $filled, isFocused: $focused) {}
        SearchBar("Search History", text: $filled, isFocused: $focused) {}
            .dynamicTypeSize(.accessibility5)
    }
    .padding(Spacing.lg)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(LinearGradient(colors: [.blue, .orange], startPoint: .top, endPoint: .bottom))
    .preferredColorScheme(.dark)
}
