// Finds icons by localized name, app file name or bundle id, ignoring case, width and accents.
import CheeksModel
import Foundation

enum ShelfSearch {
    static func results(for query: String, in items: [BarItem]) -> [BarItem] {
        let needle = fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !needle.isEmpty else { return items }
        return items.enumerated()
            .compactMap { offset, item in rank(item, needle).map { (rank: $0, offset: offset, item: item) } }
            .sorted { ($0.rank, $0.offset) < ($1.rank, $1.offset) }
            .map(\.item)
    }

    private static func rank(_ item: BarItem, _ needle: String) -> Int? {
        let names = [item.name, item.bundleURL?.deletingPathExtension().lastPathComponent].compactMap(\.self).map(fold)
        if names.contains(where: { $0.hasPrefix(needle) }) { return 0 }
        if names.contains(where: { $0.split { !$0.isLetter && !$0.isNumber }.contains { $0.hasPrefix(needle) } }) { return 1 }
        if names.contains(where: { $0.contains(needle) }) { return 2 }
        return fold(searchableBundleID(item.bundleID, needle)).contains(needle) ? 3 : nil
    }

    /// Nearly every id starts with "com.", so a plain match on "c" or "com" would return every icon.
    private static func searchableBundleID(_ id: String?, _ needle: String) -> String {
        guard let id else { return "" }
        guard !needle.contains("."), let dot = id.firstIndex(of: ".") else { return id }
        return String(id[id.index(after: dot)...])
    }

    private static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .widthInsensitive, .diacriticInsensitive], locale: nil)
    }
}
