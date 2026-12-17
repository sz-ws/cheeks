// Arrow keys, by position rather than index, so the selection goes where the eye expects across both groups.
import CoreGraphics

enum ShelfDirection { case up, down, left, right }

enum ShelfNavigation {
    static func next(from id: String?, _ direction: ShelfDirection, in layout: ShelfLayout) -> String? {
        guard let id, let frame = layout.frames[id], let index = layout.ids.firstIndex(of: id) else {
            return direction == .up || direction == .left ? layout.byImportance.last : layout.byImportance.first
        }
        switch direction {
        case .left: return layout.ids[max(index - 1, 0)]
        case .right: return layout.ids[min(index + 1, layout.ids.count - 1)]
        case .up: return nearest(to: frame, in: layout) { $0.midY < frame.minY } ?? id
        case .down: return nearest(to: frame, in: layout) { $0.midY > frame.maxY } ?? id
        }
    }

    /// Closest row first, then the closest icon in that row.
    private static func nearest(to frame: CGRect, in layout: ShelfLayout, where isBeyond: (CGRect) -> Bool) -> String? {
        layout.ids
            .compactMap { id in layout.frames[id].map { (id: id, frame: $0) } }
            .filter { isBeyond($0.frame) }
            .min { (abs($0.frame.midY - frame.midY), abs($0.frame.midX - frame.midX)) < (abs($1.frame.midY - frame.midY), abs($1.frame.midX - frame.midX)) }?
            .id
    }

    /// Where an icon arriving from the other group goes in.
    static func entry(for center: CGPoint, slots: [CGRect]) -> Int {
        slots.firstIndex { center.y < $0.maxY && center.x < $0.midX } ?? slots.count
    }

    /// The slot a dragged icon belongs to. It has to be clearly closer than the current one, or the two would swap back and forth.
    static func slot(for center: CGPoint, slots: [CGRect], current: Int) -> Int {
        func distance(_ i: Int) -> CGFloat { hypot(slots[i].midX - center.x, slots[i].midY - center.y) }
        guard slots.indices.contains(current), let best = slots.indices.min(by: { distance($0) < distance($1) }) else { return current }
        return distance(best) + 6 < distance(current) ? best : current
    }
}
