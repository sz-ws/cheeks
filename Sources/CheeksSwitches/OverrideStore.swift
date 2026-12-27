// Accessibility's preferences: who is using the permission, and the list behind the “Live Activity” switch that
// System Settings shows for each app. Written through the preferences service, like the menu bar's switches.
import Foundation
import notify

/// Replaced in tests.
@MainActor
protocol OverrideStore: AnyObject {
    /// Nil when nothing has been noted yet.
    func readUse() -> Data?
    /// The apps whose Live Activity is off. Empty when macOS has no list yet, nil when it isn't a list of names.
    func readHidden() -> [String]?
    func writeHidden(_ ids: [String]) -> Bool
}

@MainActor
final class AccessibilityStore: OverrideStore {
    private static let domain = SwitchFile.Place.accessibility.domain
    private static let useKey = "DisplayInUseState" as CFString
    private static let hiddenKey = "APIUsageLiveActivityHiddenClients" as CFString
    /// What System Settings posts after the same change. The agent rereads the list when it hears it.
    private static let didChange = "com.apple.accessibility.api-usage.live-activity-hidden-clients.changed"

    func readUse() -> Data? { read(Self.useKey) as? Data }

    func readHidden() -> [String]? {
        guard let value = read(Self.hiddenKey) else { return [] }
        return value as? [String]
    }

    func writeHidden(_ ids: [String]) -> Bool {
        let before = read(Self.hiddenKey)
        set(ids.isEmpty ? nil : ids as CFArray)
        guard CFPreferencesSynchronize(Self.domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) else {
            // A refused value would linger in this process and look saved on the next read.
            set(before)
            return false
        }
        notify_post(Self.didChange)
        return true
    }

    private func read(_ key: CFString) -> CFPropertyList? {
        CFPreferencesSynchronize(Self.domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        return CFPreferencesCopyValue(key, Self.domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }

    private func set(_ value: CFPropertyList?) {
        CFPreferencesSetValue(Self.hiddenKey, value, Self.domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }
}
