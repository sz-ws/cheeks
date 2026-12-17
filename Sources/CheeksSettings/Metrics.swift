// Spacing is grouping: `tight` inside a thing, `related` between things of one group,
// `apart` between groups. Nothing in between, so the eye can tell them apart.
import SwiftUI

enum Space {
    static let tight: CGFloat = 4
    static let related: CGFloat = 16
    static let apart: CGFloat = 34
    static let margin: CGFloat = 32
    /// Clears the close button.
    static let top: CGFloat = 48
}

extension Animation {
    static let settle = Animation.snappy(duration: 0.3)
    static let fade = Animation.easeOut(duration: 0.2)
    static let hover = Animation.easeOut(duration: 0.12)

    /// Springs move things; with Reduce Motion the same change is only a fade.
    static func settle(unless reduceMotion: Bool) -> Animation { reduceMotion ? .fade : .settle }
}

extension View {
    func face(width: CGFloat) -> some View { frame(width: width, height: width * 18 / 22) }
}
