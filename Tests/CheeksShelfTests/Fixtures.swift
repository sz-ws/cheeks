import CheeksModel
import Foundation

func item(_ id: String, name: String? = nil, bundleID: String? = nil, app: String? = nil, tucked: Bool = true) -> BarItem {
    BarItem(
        id: id, name: name ?? id, bundleID: bundleID, ownerID: id.hasPrefix("com.apple.menuextra.") ? nil : bundleID ?? id, bundleURL: app.map { URL(fileURLWithPath: "/Applications/\($0).app") },
        pid: 1, kind: .app, frame: .zero, placement: tucked ? .tucked : .visible
    )
}

func ids(_ count: Int, _ prefix: String = "t") -> [String] { (0..<count).map { "\(prefix)\($0)" } }

/// Preferences that never reach the disk.
final class MemoryDefaults: UserDefaults {
    private var values: [String: Any] = [:]
    override func object(forKey key: String) -> Any? { values[key] }
    override func set(_ value: Any?, forKey key: String) { values[key] = value }
    override func set(_ value: Bool, forKey key: String) { values[key] = value }
    override func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }
    override func stringArray(forKey key: String) -> [String]? { values[key] as? [String] }
    override func data(forKey key: String) -> Data? { values[key] as? Data }
}
