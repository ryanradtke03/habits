import Foundation
import Testing

@testable import Habits

struct BuildInfoTests {
    let built = Date(timeIntervalSince1970: 1_800_000_000)

    /// A fake profile shaped like a real one: binary signature bytes around an XML plist.
    private func profile(expiring date: String) -> Data {
        var data = Data([0x30, 0x80, 0x06, 0x09, 0x2A, 0x86])
        data.append(
            Data(
                """
                <?xml version="1.0" encoding="UTF-8"?>
                <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
                <plist version="1.0"><dict>
                <key>Name</key><string>iOS Team Provisioning Profile</string>
                <key>ExpirationDate</key><date>\(date)</date>
                </dict></plist>
                """.utf8
            )
        )
        data.append(Data([0x00, 0xA0, 0x82, 0x0F]))
        return data
    }

    @Test func readsExpiryFromTheProvisioningProfile() throws {
        let info = BuildInfo.make(builtAt: built, provisioningProfile: profile(expiring: "2027-01-22T10:00:00Z"))

        #expect(info.expirySource == .provisioningProfile)
        #expect(info.expiresAt == ISO8601DateFormatter().date(from: "2027-01-22T10:00:00Z"))
    }

    @Test func estimatesSevenDaysWithoutAProfile() {
        let info = BuildInfo.make(builtAt: built, provisioningProfile: nil)

        #expect(info.expirySource == .estimated)
        #expect(info.expiresAt == built.addingTimeInterval(7 * 86_400))
    }

    @Test func fallsBackToEstimateForAnUnreadableProfile() {
        let info = BuildInfo.make(builtAt: built, provisioningProfile: Data("garbage".utf8))
        #expect(info.expirySource == .estimated)
    }

    @Test func countsWholeDaysRemainingAndNeverGoesNegative() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let info = BuildInfo.make(builtAt: built, provisioningProfile: nil)

        #expect(info.daysRemaining(now: built, calendar: calendar) == 7)
        #expect(info.daysRemaining(now: built.addingTimeInterval(6 * 86_400), calendar: calendar) == 1)
        #expect(info.daysRemaining(now: built.addingTimeInterval(30 * 86_400), calendar: calendar) == 0)
    }

    @Test func currentBundleHasABuildDate() {
        let info = BuildInfo.current()
        #expect(info.builtAt <= .now)
        #expect(info.expiresAt > info.builtAt)
    }
}
