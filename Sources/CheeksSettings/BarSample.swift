// Icons for the welcome scene, from this Mac. The menu bar can't be read before the permission
// is granted, so these are the running apps that live only in the menu bar.
import AppKit
import CheeksModel

struct BarSample: Identifiable {
    let id: String
    let image: NSImage

    static let count = 6

    @MainActor static func fromThisMac() -> [BarSample] {
        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .accessory && $0 != .current }
            .compactMap(\.bundleURL)
            .filter(isInstalledApp)
        let unique = apps.reduce(into: [URL]()) { if !$0.contains($1) { $0.append($1) } }
        let samples = unique.prefix(count).map { BarSample(id: $0.path, image: NSWorkspace.shared.icon(forFile: $0.path)) }
        return samples + appleIcons.prefix(count - samples.count)
    }

    /// Helpers and agents also run without a Dock icon, but they sit inside another bundle.
    private static func isInstalledApp(_ url: URL) -> Bool {
        url.deletingLastPathComponent().lastPathComponent == "Applications" && !url.path.hasPrefix("/System/")
    }

    private static var appleIcons: [BarSample] {
        ["wifi", "battery.75percent", "speaker.wave.2.fill", "magnifyingglass", "switch.2", "clock"].compactMap { symbol in
            NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: 18, weight: .medium))
                .map { BarSample(id: symbol, image: $0) }
        }
    }
}
