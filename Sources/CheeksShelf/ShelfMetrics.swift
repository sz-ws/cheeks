// Every size in the shelf, in one place, so corners stay concentric and gaps keep their ratio.
import CoreGraphics

enum ShelfMetrics {
    /// App icon artwork fills about 80% of its image, so 36 pt draws a 29 pt icon.
    static let icon: CGFloat = 36
    static let tile: CGFloat = 52
    static let smallIcon: CGFloat = 25
    static let smallTile: CGFloat = 38
    static let maxColumns = 8

    static let inset: CGFloat = 12
    static let topInset: CGFloat = 8
    static let stripInset: CGFloat = 12
    /// The bar row sits in a strip of its own, as the menu bar does above it.
    static let stripPadding: CGFloat = 4
    /// Between that strip and the tucked icons. The strip's edge already separates the two.
    static let groupGap: CGFloat = 12
    static let lineGap: CGFloat = 10
    static let lineHeight: CGFloat = 28
    static let minContentWidth: CGFloat = 196
    /// Height of the area above the line when it holds a message instead of icons.
    static let messageHeight: CGFloat = 84
    static let permissionSize = CGSize(width: 296, height: 190)

    static let panelRadius: CGFloat = 24
    static let tileRadius = panelRadius - inset
    static let stripRadius = panelRadius - inset
    static let smallTileRadius = stripRadius - stripPadding
    static let shoulder: CGFloat = 10

    static let screenMargin: CGFloat = 8
    static let maxHeightShare: CGFloat = 0.6
    /// Room for the shadow under the region.
    static let shadowRoom: CGFloat = 56

    /// Where artwork starts inside a tile. Text and small icons line up with this edge, not with the tile's.
    static let artworkEdge = (tile - icon * 0.8) / 2
}
