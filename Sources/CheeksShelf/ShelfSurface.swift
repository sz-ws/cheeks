// What the region is made of: the system's glass, a hairline, and one soft shadow that only falls downward.
import SwiftUI

enum ShelfSurfaceStyle {
    case glass
    /// Glass can't be rendered off screen, so proofs use a flat tint over a pretend wallpaper.
    case standIn
}

extension EnvironmentValues {
    @Entry var shelfSurfaceStyle: ShelfSurfaceStyle = .glass
}

struct ShelfSurface: View {
    let reveal: CGFloat
    @Environment(\.shelfSurfaceStyle) private var style
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let shape = ShelfShape(reveal: reveal)
        ZStack {
            shadow(of: shape)
            if reduceTransparency {
                shape.fill(Color(nsColor: .windowBackgroundColor))
            } else if style == .standIn {
                shape.fill(tint.opacity(0.8))
            } else {
                // The tint keeps names readable when a busy or bright wallpaper sits behind the glass.
                Color.clear.glassEffect(.regular.tint(tint.opacity(0.5)), in: shape)
            }
            shape.stroke(Color.primary.opacity(colorScheme == .dark ? 0.16 : 0.1), lineWidth: 0.5)
        }
    }

    private var tint: Color { colorScheme == .dark ? Color(white: 0.11) : Color(white: 0.97) }

    /// Kept out from under the region itself, or the glass would show its own shadow through.
    private func shadow(of shape: ShelfShape) -> some View {
        shape.fill(.black)
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.42 : 0.2), radius: 16, y: 8)
            .mask { Outside(shape: shape).fill(style: FillStyle(eoFill: true)) }
            .allowsHitTesting(false)
    }
}

/// Everything around the region, as far as its shadow reaches.
private struct Outside: Shape {
    var shape: ShelfShape

    var animatableData: CGFloat {
        get { shape.animatableData }
        set { shape.animatableData = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path(rect.insetBy(dx: -ShelfMetrics.shadowRoom, dy: -ShelfMetrics.shadowRoom))
        path.addPath(shape.path(in: rect))
        return path
    }
}
