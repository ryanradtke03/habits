import UIKit

/// The system share sheet, for files SwiftUI's `ShareLink` can't report on: it says whether the
/// user finished sharing or cancelled.
enum ShareSheet {
    /// Shows the share sheet over whatever is on screen. `completion` gets true when the file was
    /// shared or saved, false when the user cancelled.
    @MainActor
    static func present(_ url: URL, completion: @escaping (Bool) -> Void) {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard var top = scene?.keyWindow?.rootViewController else {
            completion(false)
            return
        }
        while let presented = top.presentedViewController, !presented.isBeingDismissed { top = presented }

        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        controller.completionWithItemsHandler = { _, completed, _, _ in completion(completed) }
        controller.popoverPresentationController?.sourceView = top.view
        top.present(controller, animated: true)
    }
}
