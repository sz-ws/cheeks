// Where every icon sits. One set of frames drives drawing, pointer hits, arrow keys and reordering,
// so they can't disagree.
import CoreGraphics

struct ShelfLayout: Equatable {
    /// Reading order: the bar, then the tucked icons.
    let ids: [String]
    /// In grid coordinates, origin at the top-left.
    let frames: [String: CGRect]
    let smallIDs: Set<String>
    /// The bar row's background. Nil while searching.
    let strip: CGRect?
    let gridSize: CGSize
    /// What shows at once. Shorter than the grid when it has to scroll.
    let viewportHeight: CGFloat

    var width: CGFloat { gridSize.width }
    var height: CGFloat {
        viewportHeight + ShelfMetrics.lineGap + ShelfMetrics.lineHeight + ShelfMetrics.inset
    }
    var scrolls: Bool { gridSize.height > viewportHeight + 0.5 }

    /// The fewest rows that fit, then the narrowest width for them: 14 icons make 7 + 7, not 8 + 6.
    static func columns(for count: Int, limit: Int = ShelfMetrics.maxColumns) -> Int {
        guard count > 0 else { return 0 }
        let rows = (count + limit - 1) / limit
        return (count + rows - 1) / rows
    }

    /// The bar on top, as on the screen, and the tucked icons under it.
    static func browsing(tucked: [String], visible: [String], maxHeight: CGFloat) -> ShelfLayout {
        let m = ShelfMetrics.self
        let columns = columns(for: tucked.count)
        let smallLimit = Int((CGFloat(m.maxColumns) * m.tile - 2 * m.stripPadding) / m.smallTile)
        let smallColumns = min(visible.count, smallLimit)
        let tuckedWidth = CGFloat(columns) * m.tile
        let visibleWidth = CGFloat(smallColumns) * m.smallTile
        let content = max(tuckedWidth, visibleWidth + 2 * m.stripPadding, m.minContentWidth)

        // Against the right end, like the menu bar. The space left over is on the left there too.
        let visibleX = m.inset + content - m.stripPadding - visibleWidth
        let visibleRows = max(1, smallColumns == 0 ? 1 : (visible.count + smallColumns - 1) / smallColumns)
        let strip = CGRect(
            x: m.inset, y: m.stripInset,
            width: content, height: CGFloat(visibleRows) * m.smallTile + 2 * m.stripPadding
        )
        var frames = grid(visible, columns: smallColumns, side: m.smallTile, origin: CGPoint(x: visibleX, y: strip.minY + m.stripPadding))

        // A lone short row is centred; anything taller reads as a grid and keeps its left edge.
        let tuckedX = m.inset + (tucked.count <= columns ? (content - tuckedWidth) / 2 : 0)
        let tuckedY = strip.maxY + m.groupGap
        frames.merge(grid(tucked, columns: columns, side: m.tile, origin: CGPoint(x: tuckedX, y: tuckedY))) { a, _ in a }

        // Without tucked icons, one empty row stays as the place to drop some.
        let bottom = max(frames.values.map(\.maxY).max() ?? 0, tuckedY + m.tile)
        return ShelfLayout(
            ids: visible + tucked, frames: frames, smallIDs: Set(visible), strip: strip,
            gridSize: CGSize(width: content + 2 * m.inset, height: bottom),
            viewportHeight: viewport(for: bottom, firstRow: tuckedY, maxHeight: maxHeight)
        )
    }

    /// Results flow into one grid directly under the bar, and the region closes up to them.
    /// The width stays, so tiles and the search line only ever move vertically.
    static func searching(results: [String], within browsing: ShelfLayout, maxHeight: CGFloat) -> ShelfLayout {
        let m = ShelfMetrics.self
        let columns = max(1, Int((browsing.width - 2 * m.inset) / m.tile))
        let frames = grid(results, columns: columns, side: m.tile, origin: CGPoint(x: m.inset, y: m.topInset))
        // Without results, one row's height holds the message.
        let bottom = frames.values.map(\.maxY).max() ?? m.topInset + m.tile
        return ShelfLayout(
            ids: results, frames: frames, smallIDs: [], strip: nil,
            gridSize: CGSize(width: browsing.width, height: bottom),
            viewportHeight: viewport(for: bottom, firstRow: m.topInset, maxHeight: maxHeight)
        )
    }

    /// Screen x of the region's left edge: centred under the face, kept on screen.
    static func leading(width: CGFloat, anchorX: CGFloat, screenWidth: CGFloat) -> CGFloat {
        let margin = ShelfMetrics.screenMargin + ShelfMetrics.shoulder
        return max(margin, min(anchorX - width / 2, screenWidth - margin - width)).rounded()
    }

    /// The tucked icons are what people open the shelf for, so the keyboard starts with them.
    var byImportance: [String] { ids.filter { !smallIDs.contains($0) } + ids.filter(smallIDs.contains) }

    /// Whether something dragged here is over the bar row. The margin keeps it from flickering at the border.
    func isOverBar(_ point: CGPoint, wasOverBar: Bool) -> Bool {
        guard let strip else { return false }
        return point.y < strip.maxY + (wasOverBar ? 14 : 0)
    }

    func id(at point: CGPoint) -> String? { ids.first { frames[$0]?.contains(point) == true } }

    private static func grid(_ ids: [String], columns: Int, side: CGFloat, origin: CGPoint) -> [String: CGRect] {
        Dictionary(uniqueKeysWithValues: ids.enumerated().map { index, id in
            let x = origin.x + CGFloat(index % columns) * side
            let y = origin.y + CGFloat(index / columns) * side
            return (id, CGRect(x: x, y: y, width: side, height: side))
        })
    }

    /// When it must scroll, cut a row in half: the cut is what says there is more.
    private static func viewport(for height: CGFloat, firstRow: CGFloat, maxHeight: CGFloat) -> CGFloat {
        let m = ShelfMetrics.self
        let available = maxHeight - m.lineGap - m.lineHeight - m.inset
        guard height > available else { return height }
        let rows = ((available - firstRow) / m.tile - 0.5).rounded(.down)
        return firstRow + (max(rows, 1) + 0.5) * m.tile
    }
}
