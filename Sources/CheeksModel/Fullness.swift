// How stuffed the hamster looks for a given number of tucked icons.
import CoreGraphics

public enum Fullness {
    /// Past a dozen the face can't get any rounder, so the count stops mattering.
    public static let stuffedCount = 12

    public static func of(tuckedCount: Int) -> CGFloat {
        CGFloat(min(max(tuckedCount, 0), stuffedCount)) / CGFloat(stuffedCount)
    }
}
