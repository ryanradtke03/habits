import SwiftUI

extension View {
    /// For a tab's main scroll view: makes the large title shrink and grow with it.
    ///
    /// In a `TabView` inside a `NavigationStack`, SwiftUI ties the title to the tab that opens first.
    /// On the other tab the title would stay on top of the list, and the list would jump when you
    /// come back to it.
    func drivesLargeTitle() -> some View {
        background {
            LargeTitleDriver()
                .accessibilityHidden(true)
        }
    }
}

private struct LargeTitleDriver: UIViewRepresentable {
    func makeUIView(context: Context) -> MarkerView { MarkerView() }
    func updateUIView(_ view: MarkerView, context: Context) {}

    /// Enters the window whenever its tab is shown, which is when the title must change lists.
    final class MarkerView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            // The tab knows its scroll view only after this update.
            Task { [weak self] in self?.connectTitle() }
        }

        private func connectTitle() {
            guard window != nil else { return }
            let controllers = sequence(first: self as UIResponder, next: \.next).compactMap { $0 as? UIViewController }
            guard let page = controllers.first(where: { $0.parent is UINavigationController }),
                let tab = controllers.first(where: { $0.parent is UITabBarController }),
                let scrollView = tab.contentScrollView(for: .top)
            else { return }
            page.setContentScrollView(scrollView, for: .top)
        }
    }
}
