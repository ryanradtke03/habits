import Foundation

/// When this build was made and when the free-account install stops opening.
///
/// Apps signed with the free Personal Team expire 7 days after signing. On a device the real
/// date comes from the embedded provisioning profile; elsewhere (the simulator) it is estimated
/// as the build date plus 7 days.
nonisolated struct BuildInfo: Equatable {
    /// "1.0 (1)" from the bundle.
    static func version(bundle: Bundle = .main) -> String {
        let short = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(short) (\(build))"
    }

    enum ExpirySource: Equatable {
        case provisioningProfile
        case estimated
    }

    static let freeAccountLifetime: TimeInterval = 7 * 86_400

    let builtAt: Date
    let expiresAt: Date
    let expirySource: ExpirySource

    /// Whole days left before the install stops opening, never below zero.
    func daysRemaining(now: Date = .now, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: now)
        let end = calendar.startOfDay(for: expiresAt)
        return max(0, calendar.dateComponents([.day], from: start, to: end).day ?? 0)
    }

    /// Reads the current app bundle.
    static func current(bundle: Bundle = .main) -> BuildInfo {
        let executable = bundle.executableURL?.path
        let attributes = executable.flatMap { try? FileManager.default.attributesOfItem(atPath: $0) }
        let builtAt = attributes?[.modificationDate] as? Date ?? .now
        let profile = bundle.url(forResource: "embedded", withExtension: "mobileprovision")
            .flatMap { try? Data(contentsOf: $0) }
        return make(builtAt: builtAt, provisioningProfile: profile)
    }

    /// Builds the info from a build date and the raw provisioning profile, if there is one.
    static func make(builtAt: Date, provisioningProfile: Data?) -> BuildInfo {
        if let profile = provisioningProfile, let expiry = expirationDate(inProfile: profile) {
            return BuildInfo(builtAt: builtAt, expiresAt: expiry, expirySource: .provisioningProfile)
        }
        return BuildInfo(
            builtAt: builtAt,
            expiresAt: builtAt.addingTimeInterval(freeAccountLifetime),
            expirySource: .estimated
        )
    }

    /// A `.mobileprovision` is a signed wrapper around an XML plist. Pull out the plist and
    /// read `ExpirationDate`.
    static func expirationDate(inProfile data: Data) -> Date? {
        guard let start = data.range(of: Data("<?xml".utf8)),
            let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex)
        else { return nil }
        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any]
        return plist?["ExpirationDate"] as? Date
    }
}
