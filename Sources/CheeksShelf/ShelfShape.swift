// The menu bar, grown downward: square where it meets the bar, small flared shoulders, round at the bottom.
// `reveal` unrolls it from the bar. The path starts `overhang` above the bar's edge, outside the window,
// so the material's bright rim never draws a seam against the bar.
import SwiftUI

struct ShelfShape: Shape {
    static let overhang: CGFloat = 24
    var reveal: CGFloat

    var animatableData: CGFloat {
        get { reveal }
        set { reveal = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let top = rect.minY + Self.overhang
        let height = max(0, (rect.maxY - top) * reveal)
        let shoulder = min(ShelfMetrics.shoulder, height / 2)
        let radius = min(ShelfMetrics.panelRadius, max(0, height - shoulder) / Self.reach)
        let left = rect.minX + ShelfMetrics.shoulder, right = rect.maxX - ShelfMetrics.shoulder
        let bottom = top + height
        // A continuous corner: starts turning earlier than an arc, but passes through the arc's midpoint.
        let start = radius * Self.reach, handle = radius * 0.354

        var path = Path()
        path.move(to: CGPoint(x: left - shoulder, y: rect.minY))
        path.addLine(to: CGPoint(x: right + shoulder, y: rect.minY))
        path.addLine(to: CGPoint(x: right + shoulder, y: top))
        path.addQuadCurve(to: CGPoint(x: right, y: top + shoulder), control: CGPoint(x: right, y: top))
        path.addLine(to: CGPoint(x: right, y: bottom - start))
        path.addCurve(to: CGPoint(x: right - start, y: bottom), control1: CGPoint(x: right, y: bottom - handle), control2: CGPoint(x: right - handle, y: bottom))
        path.addLine(to: CGPoint(x: left + start, y: bottom))
        path.addCurve(to: CGPoint(x: left, y: bottom - start), control1: CGPoint(x: left + handle, y: bottom), control2: CGPoint(x: left, y: bottom - handle))
        path.addLine(to: CGPoint(x: left, y: top + shoulder))
        path.addQuadCurve(to: CGPoint(x: left - shoulder, y: top), control: CGPoint(x: left, y: top))
        path.closeSubpath()
        return path
    }

    private static let reach: CGFloat = 1.28
}
