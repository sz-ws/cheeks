// The hamster in the two forms the app needs: a template image for the menu bar
// and a SwiftUI view for everywhere else. Both fill CheeksOutline.
import AppKit
import CheeksModel
import SwiftUI

public enum CheeksGlyph {
    /// Template image for the menu bar. fullness 0 = slim cheeks, 1 = stuffed.
    /// Every fullness has the same size, so the status item never changes width.
    @MainActor public static func menuBarImage(fullness: CGFloat) -> NSImage {
        let image = NSImage(size: CheeksOutline.canvas, flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.addPath(CheeksOutline.path(in: rect, fullness: fullness))
            context.setFillColor(.black)
            context.fillPath()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = description(fullness: fullness)
        return image
    }

    private static func description(fullness: CGFloat) -> String {
        switch fullness {
        case ..<0.15: tr("Cheeks，頰囊是空的", "Cheeks, empty")
        case ..<0.85: tr("Cheeks，頰囊裡有圖示", "Cheeks, holding icons")
        default: tr("Cheeks，頰囊塞滿了", "Cheeks, full")
        }
    }
}

/// The same face at any size, filled with the foreground style. It carries no
/// animation of its own: the caller's transaction decides, Reduce Motion included.
public struct CheeksFace: View {
    let fullness: CGFloat
    public init(fullness: CGFloat) { self.fullness = fullness }

    public var body: some View {
        CheeksShape(fullness: fullness)
            .aspectRatio(CheeksOutline.canvas, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

public struct CheeksShape: Shape {
    public var fullness: CGFloat
    public init(fullness: CGFloat) { self.fullness = fullness }

    public var animatableData: CGFloat {
        get { fullness }
        set { fullness = newValue }
    }

    public func path(in rect: CGRect) -> Path {
        Path(CheeksOutline.path(in: rect, fullness: fullness))
    }
}
