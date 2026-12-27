// Who is using “System & App Protection Override” right now, as macOS's accessibility agent notes it down
// (measured on 27.4: a property list, version 1, inside the value `DisplayInUseState`).
import Foundation

public struct OverrideClient: Hashable, Sendable {
    /// A bundle id, or the path of a program without one. The same form macOS keeps its own per-app switch under.
    public let id: String
    public let name: String
    public let path: String?
}

enum OverrideUse {
    /// Nil when the note isn't in the form we know: then nobody can say who is using the permission.
    static func clients(in data: Data) -> [OverrideClient]? {
        guard let entries = state(in: data)?["clients"] as? [[String: Any]] else { return nil }
        let clients = entries.map { client($0["client"]) }
        // One we can't name could be anybody, so the whole answer is worth nothing.
        return clients.contains(nil) ? nil : unique(clients.compactMap(\.self))
    }

    /// Everyone who has used it since login. Only for offering them in Settings, so whoever can't be named is left out.
    static func recent(in data: Data) -> [OverrideClient] {
        let entries = state(in: data)?["usage"] as? [[String: Any]] ?? []
        return unique(entries.compactMap { client($0["source"]) })
    }

    private static func state(in data: Data) -> [String: Any]? {
        let state = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any]
        return state?["version"] as? Int == 1 ? state : nil
    }

    private static func client(_ entry: Any?) -> OverrideClient? {
        guard let entry = entry as? [String: Any], let id = (entry["identityKey"] as? String).flatMap(plainID) else { return nil }
        let name = plainName(entry["displayName"] as? String ?? "")
        return OverrideClient(id: id, name: name.isEmpty ? id : name, path: entry["bundlePath"] as? String)
    }

    /// Apps name themselves, so the name could be anything. One short line is all it gets.
    private static func plainName(_ name: String) -> String {
        String(name.split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(60))
    }

    private static func unique(_ clients: [OverrideClient]) -> [OverrideClient] {
        var seen: Set<String> = []
        return clients.filter { seen.insert($0.id).inserted }
    }

    private static func plainID(_ key: String) -> String? {
        for prefix in ["bundle:", "path:"] where key.hasPrefix(prefix) && key.count > prefix.count {
            return String(key.dropFirst(prefix.count))
        }
        return nil
    }
}
