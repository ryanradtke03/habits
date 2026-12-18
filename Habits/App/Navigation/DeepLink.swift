import Foundation

/// Turns `habits://` URLs into navigation paths.
///
/// Supported: `habits://gym/session/<uuid>`. Anything else returns nil and the app stays where it is.
enum DeepLink {
    static let scheme = "habits"

    /// The full stack to show for a URL, root first, or nil if the URL isn't one we handle.
    static func path(for url: URL) -> [AppRoute]? {
        guard url.scheme?.lowercased() == scheme,
            let host = url.host()?.lowercased()
        else { return nil }

        let parts = url.pathComponents.filter { $0 != "/" }
        switch (host, parts.count) {
        case ("gym", 2) where parts[0].lowercased() == "session":
            guard let id = UUID(uuidString: parts[1]) else { return nil }
            return [.space(.gym), .gymSession(id)]
        default:
            return nil
        }
    }

    /// The link that opens a session, e.g. for the Live Activity.
    static func url(forSession id: UUID) -> URL {
        URL(string: "\(scheme)://gym/session/\(id.uuidString)")!
    }
}
