import SwiftUI

/// The frame every sheet uses: an inline title, Cancel in the top bar, and swipe down to close.
///
/// Pass `hasChanges` when the sheet holds something unsaved. Cancel and swipe down then ask
/// "Discard changes?" first, or name what is lost with `discarding`. Add a save button with
/// `.toolbar` on the content.
struct SheetScaffold<Content: View>: View {
    let title: String
    let hasChanges: Bool
    let discarding: String
    let content: Content

    @Environment(\.dismiss) private var dismiss
    @State private var confirmingDiscard = false

    init(
        _ title: String, hasChanges: Bool = false, discarding: String = "changes", @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.hasChanges = hasChanges
        self.discarding = discarding
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            if hasChanges {
                                confirmingDiscard = true
                            } else {
                                dismiss()
                            }
                        }
                        .discardChangesDialog(discarding, isPresented: $confirmingDiscard) { dismiss() }
                    }
                }
        }
        .interactiveDismissDisabled(hasChanges)
        .background(SheetDismissAttemptReader { confirmingDiscard = true })
    }
}

extension View {
    /// Asks "Discard changes?" before `onDiscard` throws unsaved edits away. Attach it to the
    /// Cancel button, so the question appears next to it. `what` replaces "changes".
    func discardChangesDialog(
        _ what: String = "changes", isPresented: Binding<Bool>, onDiscard: @escaping () -> Void
    ) -> some View {
        confirmationDialog("Discard \(what)?", isPresented: isPresented, titleVisibility: .visible) {
            Button("Discard \(what)", role: .destructive, action: onDiscard)
            Button("Keep editing", role: .cancel) {}
        }
        .dsHaptic(.warning, when: isPresented.wrappedValue)
    }
}

/// Reports a swipe down on a sheet that `interactiveDismissDisabled` blocked.
///
/// SwiftUI blocks the swipe but has no callback for it on iOS, so this listens to UIKit's. It
/// sits in front of SwiftUI's own sheet delegate and passes everything else through to it.
private struct SheetDismissAttemptReader: UIViewControllerRepresentable {
    let onAttempt: () -> Void

    func makeUIViewController(context: Context) -> Reader { Reader() }

    func updateUIViewController(_ reader: Reader, context: Context) {
        reader.relay.onAttempt = onAttempt
        reader.install()
    }

    final class Reader: UIViewController {
        let relay = Relay()

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            install()
        }

        /// Safe to call repeatedly: SwiftUI may put its own delegate back.
        func install() {
            // The sheet is the topmost ancestor. Asking this controller for its own presentation
            // controller would make a new, unused one.
            var sheet: UIViewController = self
            while let parent = sheet.parent { sheet = parent }
            guard sheet !== self, sheet.presentingViewController != nil,
                let presentation = sheet.presentationController, presentation.delegate !== relay
            else { return }
            relay.original = presentation.delegate
            presentation.delegate = relay
        }
    }

    final class Relay: NSObject, UIAdaptivePresentationControllerDelegate {
        weak var original: (any UIAdaptivePresentationControllerDelegate)?
        var onAttempt: () -> Void = {}

        func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
            original?.presentationControllerDidAttemptToDismiss?(presentationController)
            onAttempt()
        }

        override func responds(to selector: Selector!) -> Bool {
            super.responds(to: selector) || original?.responds(to: selector) == true
        }

        override func forwardingTarget(for selector: Selector!) -> Any? {
            original?.responds(to: selector) == true ? original : super.forwardingTarget(for: selector)
        }
    }
}

#Preview {
    @Previewable @State var changed = false

    Color.ds.bg
        .sheet(isPresented: .constant(true)) {
            SheetScaffold("New workout", hasChanges: changed) {
                Toggle("Unsaved change", isOn: $changed)
                    .padding(Spacing.lg)
            }
        }
        .preferredColorScheme(.dark)
}
