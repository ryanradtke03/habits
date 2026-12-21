import SwiftUI

extension EnvironmentValues {
    /// Where zoom sources and the screens that zoom out of them meet. Set once by `RootView`, so a
    /// row, a button and the screen or sheet it opens can find each other anywhere in the app.
    @Entry var zoomNamespace: Namespace.ID?
}

extension View {
    /// Marks a view that a pushed screen or sheet zooms out of, by a shared ID.
    func zoomSource(_ id: some Hashable) -> some View {
        modifier(ZoomSourceModifier(id: AnyHashable(id)))
    }

    /// Zooms this pushed screen or sheet out of the view marked `zoomSource(id)`, and back into it
    /// when it closes. With no such view on screen it opens the usual way. Under Reduce Motion the
    /// system fades instead.
    func zoomTransition(from id: some Hashable) -> some View {
        modifier(ZoomTransitionModifier(id: AnyHashable(id)))
    }
}

private struct ZoomSourceModifier: ViewModifier {
    let id: AnyHashable
    @Environment(\.zoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if let namespace {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}

private struct ZoomTransitionModifier: ViewModifier {
    let id: AnyHashable
    @Environment(\.zoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if let namespace {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            content
        }
    }
}
