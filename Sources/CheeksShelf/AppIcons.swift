// App icons, drawn once at the size the shelf shows them and kept for the life of the app.
import AppKit

@MainActor
final class AppIcons {
    static let shared = AppIcons()
    private var cache: [URL: NSImage] = [:]

    func image(for bundleURL: URL) -> NSImage {
        if let cached = cache[bundleURL] { return cached }
        let source = NSWorkspace.shared.icon(forFile: bundleURL.path)
        let size = NSSize(width: ShelfMetrics.icon, height: ShelfMetrics.icon)
        let image = flattened(source, size: size) ?? source
        cache[bundleURL] = image
        return image
    }

    /// Without this, AppKit searches the icon's dozen representations on every draw.
    private func flattened(_ source: NSImage, size: NSSize) -> NSImage? {
        let scale = NSScreen.screens.map(\.backingScaleFactor).max() ?? 2
        var rect = CGRect(x: 0, y: 0, width: size.width * scale, height: size.height * scale)
        guard let bitmap = source.cgImage(forProposedRect: &rect, context: nil, hints: [.interpolation: NSImageInterpolation.high.rawValue]) else { return nil }
        return NSImage(cgImage: bitmap, size: size)
    }
}
