// Which icons the shelf shows and in what order. The bar row mirrors the menu bar exactly, so nothing is hidden or
// reordered there; the tucked icons come pinned first, then in the user's order, then in menu bar order.
import CheeksModel

struct ShelfArrangement: Equatable {
    let tucked: [BarItem]
    let visible: [BarItem]

    var all: [BarItem] { tucked + visible }
    var isEmpty: Bool { tucked.isEmpty && visible.isEmpty }

    init(items: [BarItem], pinned: [String], order: [String], excluded: [String], pendingBar: [String]? = nil) {
        let pinned = Set(pinned), excluded = Set(excluded)
        let rank = Dictionary(order.enumerated().map { ($1, $0) }, uniquingKeysWith: min)
        var seen = Set<String>()
        let unique = items.filter { seen.insert($0.id).inserted }
        if let pendingBar {
            visible = pendingBar.compactMap { id in unique.first { $0.id == id } }
        } else {
            visible = unique.filter { $0.placement == .visible }
        }
        let shown = Set(visible.map(\.id))
        tucked = unique
            .filter { !excluded.contains($0.id) && !shown.contains($0.id) }
            .enumerated()
            .sorted { a, b in
                let left = (pinned.contains(a.element.id) ? 0 : 1, rank[a.element.id] ?? .max, a.offset)
                let right = (pinned.contains(b.element.id) ? 0 : 1, rank[b.element.id] ?? .max, b.offset)
                return left < right
            }
            .map(\.element)
    }
}

enum ShelfReorder {
    /// Moves `id` to `index`, without letting it cross between pinned and unpinned icons.
    static func move(_ id: String, to index: Int, in ids: [String], pinned: Set<String>) -> [String] {
        guard ids.contains(id) else { return ids }
        var moved = ids.filter { $0 != id }
        let boundary = moved.filter(pinned.contains).count
        let range = pinned.contains(id) ? 0...boundary : boundary...moved.count
        moved.insert(id, at: min(max(index, range.lowerBound), range.upperBound))
        return moved
    }

    /// Writes a new sequence into the saved order. Icons whose apps aren't running keep their places.
    static func merge(_ sequence: [String], into saved: [String]) -> [String] {
        let present = Set(sequence)
        let slots = saved + sequence.filter { !saved.contains($0) }
        var next = sequence.makeIterator()
        return slots.compactMap { present.contains($0) ? next.next() : $0 }
    }
}
