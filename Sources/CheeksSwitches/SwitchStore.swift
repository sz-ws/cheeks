// Reads and writes the switch list through macOS's preferences service, which is what makes Control Center notice.
// Writing the file directly would change nothing until the next login.
import Foundation

/// Where the list lives. Replaced in tests.
@MainActor
protocol SwitchStore: AnyObject {
    func read() -> Data?
    func write(_ data: Data) -> Bool
}

@MainActor
final class ControlCenterStore: SwitchStore {
    private static let key = "trackedApplications" as CFString
    private static let domain = SwitchFile.Place.menuBar.domain

    func read() -> Data? {
        CFPreferencesAppSynchronize(Self.domain)
        return CFPreferencesCopyAppValue(Self.key, Self.domain) as? Data
    }

    func write(_ data: Data) -> Bool {
        let before = CFPreferencesCopyAppValue(Self.key, Self.domain)
        CFPreferencesSetAppValue(Self.key, data as CFData, Self.domain)
        if CFPreferencesAppSynchronize(Self.domain) { return true }
        // A refused value would linger in this process and look saved on the next read.
        CFPreferencesSetAppValue(Self.key, before, Self.domain)
        return false
    }
}
