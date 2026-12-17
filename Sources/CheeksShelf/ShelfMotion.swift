// The shelf's few motions. One progress value drives the whole opening, so reversing halfway is free.
import SwiftUI

enum ShelfMotion {
    static let open = Animation.snappy(duration: 0.28)
    static let closeDuration = 0.17
    static let close = Animation.easeOut(duration: closeDuration)
    static let move = Animation.snappy(duration: 0.26)
    static let hover = Animation.easeOut(duration: 0.12)

    /// 90 ms of the 280 ms opening separate the first icon from the last.
    private static let staggerShare: CGFloat = 0.32

    static func arrival(_ reveal: CGFloat, index: Int, count: Int) -> CGFloat {
        let delay = count > 1 ? staggerShare * CGFloat(index) / CGFloat(count - 1) : 0
        return min(max((reveal - delay) / (1 - staggerShare), 0), 1)
    }
}

/// An icon coming out of the face: a little closer to it, and fainter, the earlier it is.
struct Arrival: ViewModifier, Animatable {
    var reveal: CGFloat
    let index: Int
    let count: Int
    /// From the icon to the face.
    let direction: CGVector
    let reduceMotion: Bool

    nonisolated var animatableData: CGFloat {
        get { reveal }
        set { reveal = newValue }
    }

    func body(content: Content) -> some View {
        let progress = ShelfMotion.arrival(reveal, index: index, count: count)
        let length = max(hypot(direction.dx, direction.dy), 1)
        let distance = reduceMotion ? 0 : 16 * (1 - progress)
        content
            .opacity(progress)
            .offset(x: direction.dx / length * distance, y: direction.dy / length * distance)
    }
}
