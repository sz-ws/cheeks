// The face in the menu bar.
import AppKit
import CheeksMark
import CheeksModel

@MainActor
final class StatusItemController {
    enum Click { case toggleShelf, toggleTidy, menu }

    /// The glyph is 22 pt wide and macOS adds 8 on each side, which spaces it like its neighbours.
    static let length: CGFloat = 24
    private static let autosaveName = "cheeks"

    let item: NSStatusItem
    var onClick: (Click) -> Void = { _ in }

    private let face = FaceView()
    private var fullness: CGFloat = 0
    private var animation: Task<Void, Never>?

    init() {
        Self.startAtTrailingEndOnFirstLaunch()
        item = NSStatusBar.system.statusItem(withLength: Self.length)
        item.autosaveName = Self.autosaveName
        guard let button = item.button else { return }
        button.target = self
        button.action = #selector(didClick)
        button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        (button.cell as? NSButtonCell)?.highlightsBy = []
        button.setAccessibilityLabel("Cheeks")
        button.setAccessibilityHelp(tr("展開所有選單列圖示", "Shows every menu bar icon"))
        pinFace(in: button)
        face.image = CheeksGlyph.menuBarImage(fullness: 0)
    }

    func showTidy(_ isTidy: Bool) {
        item.button?.setAccessibilityValue(isTidy ? tr("選單列已整理", "Menu bar tidied") : tr("選單列未整理", "Menu bar not tidied"))
    }

    // MARK: - Place

    /// The face's slot, full bar height, in AppKit screen coordinates. Nil while macOS isn't drawing the item.
    var anchor: CGRect? {
        guard let window = item.button?.window, window.screen != nil, window.frame.width > 0 else { return nil }
        let slot = window.convertToScreen(face.convert(face.bounds, to: nil))
        return CGRect(x: slot.minX, y: window.frame.minY, width: slot.width, height: window.frame.height)
    }

    /// macOS measures this from the right end of the bar. Written once: from then on it holds the user's own ⌘-drag.
    private static func startAtTrailingEndOnFirstLaunch() {
        let key = "NSStatusItem Preferred Position \(autosaveName)"
        guard UserDefaults.standard.object(forKey: key) == nil else { return }
        UserDefaults.standard.set(1, forKey: key)
    }

    private func pinFace(in button: NSStatusBarButton) {
        face.translatesAutoresizingMaskIntoConstraints = false
        face.imageScaling = .scaleNone
        button.addSubview(face)
        NSLayoutConstraint.activate([
            face.trailingAnchor.constraint(equalTo: button.trailingAnchor),
            face.widthAnchor.constraint(equalToConstant: Self.length),
            face.topAnchor.constraint(equalTo: button.topAnchor),
            face.bottomAnchor.constraint(equalTo: button.bottomAnchor),
        ])
    }

    // MARK: - Clicks

    /// macOS 27 delivers right-clicks as ordinary ones and strips the event's modifiers, so both are read live.
    @objc private func didClick() {
        let buttons = NSEvent.pressedMouseButtons
        let modifiers = NSEvent.modifierFlags
        Log.app.debug("Clicked: buttons \(buttons), modifiers \(modifiers.rawValue)")
        if buttons & 2 != 0 || modifiers.contains(.control) {
            onClick(.menu)
        } else if modifiers.contains(.option) {
            onClick(.toggleTidy)
        } else {
            onClick(.toggleShelf)
        }
    }

    // MARK: - Cheeks

    func setFullness(_ target: CGFloat) {
        guard target != fullness else { return }
        animation?.cancel()
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            draw(target)
            return
        }
        let start = fullness
        animation = Task { [weak self] in
            let frames = 10
            for frame in 1...frames {
                try? await Task.sleep(for: .milliseconds(30))
                guard !Task.isCancelled else { return }
                let progress = CGFloat(frame) / CGFloat(frames)
                let eased = 1 - pow(1 - progress, 3)
                self?.draw(start + (target - start) * eased)
            }
        }
    }

    private func draw(_ value: CGFloat) {
        fullness = value
        face.image = CheeksGlyph.menuBarImage(fullness: value)
    }
}

/// Lets every click through to the status button underneath.
private final class FaceView: NSImageView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
