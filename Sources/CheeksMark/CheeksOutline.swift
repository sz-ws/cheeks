// The hamster, as one closed outline with its eyes and nose cut out of it.
// The menu bar glyph, the SwiftUI face and the app icon all fill this same path.
import CoreGraphics

public enum CheeksOutline {
    /// The design grid is the menu bar slot itself, so one unit is one point at 18 pt.
    public static let canvas = CGSize(width: 22, height: 18)

    /// fullness 0 = slim, 1 = stuffed. Fits the 22:18 canvas, centred, inside `rect`.
    public static func path(in rect: CGRect, fullness: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let scale = min(rect.width / canvas.width, rect.height / canvas.height)
        let fit = CGAffineTransform(
            a: scale, b: 0, c: 0, d: scale,
            tx: rect.midX, ty: rect.midY - canvas.height / 2 * scale)
        // Never fully slim: below about 0.3 the silhouette stops being a hamster and reads as a bear.
        let leanest: CGFloat = 0.3
        let pose = Pose(fullness: leanest + (1 - leanest) * min(max(fullness, 0), 1))
        addHead(pose, to: path, fit)
        for side in [-1.0, 1.0] {
            addDisc(x: side * pose.earX, y: pose.earY, radius: pose.earRadius, hole: false, to: path, fit)
            addDisc(x: side * pose.eyeX, y: pose.eyeY, radius: pose.eyeRadius, hole: true, to: path, fit)
        }
        addNose(pose, to: path, fit)
        return path
    }

    // x is measured from the centre line, y from the top of the canvas.
    private struct Pose {
        let top = 2.05, earX = 4.85, earY = 3.0, earRadius = 1.95
        let eyeX = 3.45, eyeRadius = 1.2
        let temple, templeY, cheek, cheekY, pouch, pouchY, chin, slope, cheekPull, pouchPull, chinPull, shoulder, eyeY, noseY: CGFloat

        init(fullness f: CGFloat) {
            func mix(_ slim: CGFloat, _ stuffed: CGFloat) -> CGFloat { slim + (stuffed - slim) * f }
            temple = mix(5.8, 5.9)
            templeY = mix(5.0, 4.6)
            cheek = mix(6.2, 10.9)
            cheekY = mix(10.4, 11.4)
            pouch = mix(3.1, 5.8)
            pouchY = mix(15.4, 16.8)
            chin = mix(16.3, 16.0)
            slope = mix(0.55, 0)
            cheekPull = mix(0.41, 0.58)
            pouchPull = mix(0.62, 0.55)
            chinPull = mix(0.3, 0.42)
            shoulder = mix(3.2, 6.1)
            eyeY = mix(9.05, 8.75)
            noseY = mix(10.6, 10.2)
        }
    }

    // One half, crown to chin, then the same four curves mirrored back up.
    private static func addHead(_ p: Pose, to path: CGMutablePath, _ t: CGAffineTransform) {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        let crown = point(0, p.top), chin = point(0, p.chin)
        let reach = (p.cheek - p.pouch) * p.pouchPull
        let tuck = p.pouch * p.chinPull
        let half: [(control1: CGPoint, control2: CGPoint, end: CGPoint)] = [
            (point(p.temple * 0.62, p.top), point(p.temple, p.templeY - 1.9), point(p.temple, p.templeY)),
            (point(p.temple, p.templeY + 0.7), point(p.cheek, p.cheekY - p.shoulder), point(p.cheek, p.cheekY)),
            (point(p.cheek, p.cheekY + (p.pouchY - p.cheekY) * p.cheekPull), point(p.pouch + reach, p.pouchY - reach * p.slope), point(p.pouch, p.pouchY)),
            (point(p.pouch - tuck, p.pouchY + tuck * p.slope), point(p.pouch * 0.36, p.chin), chin),
        ]
        func mirrored(_ q: CGPoint) -> CGPoint { point(-q.x, q.y) }

        path.move(to: crown, transform: t)
        for curve in half {
            path.addCurve(to: curve.end, control1: curve.control1, control2: curve.control2, transform: t)
        }
        for index in half.indices.reversed() {
            let end = index == 0 ? crown : half[index - 1].end
            path.addCurve(to: mirrored(end), control1: mirrored(half[index].control2), control2: mirrored(half[index].control1), transform: t)
        }
        path.closeSubpath()
    }

    // Holes wind against the head, so the default non-zero fill leaves them open
    // while the overlapping ears still merge into it.
    private static func addDisc(x: CGFloat, y: CGFloat, radius: CGFloat, hole: Bool, to path: CGMutablePath, _ t: CGAffineTransform) {
        path.move(to: CGPoint(x: x + radius, y: y), transform: t)
        path.addArc(center: CGPoint(x: x, y: y), radius: radius, startAngle: 0, endAngle: hole ? -2 * .pi : 2 * .pi, clockwise: hole, transform: t)
        path.closeSubpath()
    }

    private static func addNose(_ p: Pose, to path: CGMutablePath, _ t: CGAffineTransform) {
        let w = 0.9, h = 1.0
        path.move(to: CGPoint(x: 0, y: p.noseY + h), transform: t)
        path.addCurve(to: CGPoint(x: w, y: p.noseY), control1: CGPoint(x: 0.5, y: p.noseY + h), control2: CGPoint(x: w, y: p.noseY + 0.6), transform: t)
        path.addCurve(to: CGPoint(x: -w, y: p.noseY), control1: CGPoint(x: w, y: p.noseY - 0.6), control2: CGPoint(x: -w, y: p.noseY - 0.6), transform: t)
        path.addCurve(to: CGPoint(x: 0, y: p.noseY + h), control1: CGPoint(x: -w, y: p.noseY + 0.6), control2: CGPoint(x: -0.5, y: p.noseY + h), transform: t)
        path.closeSubpath()
    }
}
