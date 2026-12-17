// A window that takes the keyboard without activating Cheeks, so the app in front stays in front.
import AppKit
import CheeksModel
import SwiftUI

final class ShelfPanel: NSPanel {
    private let session: ShelfSession

    init(session: ShelfSession) {
        self.session = session
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        acceptsMouseMovedEvents = true
        title = tr("選單列圖示", "Menu bar icons")
        let host = FirstClickHost(rootView: ShelfView(session: session))
        host.sizingOptions = []
        contentView = host
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    /// AppKit would otherwise nudge the window away from the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
    override func cancelOperation(_ sender: Any?) { session.escape() }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, event.keyCode == 49, !session.isSearching, session.target != nil {
            session.activateTarget()
            return
        }
        super.sendEvent(event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        guard modifiers == .command, let key = event.charactersIgnoringModifiers else { return super.performKeyEquivalent(with: event) }
        if let number = Int(key), (1...9).contains(number) {
            session.choose(position: number - 1)
            return true
        }
        // Cheeks has no menu bar of its own, so nothing else would route the editing shortcuts.
        let editing: [String: Selector] = [
            "a": #selector(NSText.selectAll), "c": #selector(NSText.copy(_:)), "v": #selector(NSText.paste), "x": #selector(NSText.cut),
        ]
        if key == "," {
            session.openSettings()
            return true
        }
        if let action = editing[key] { return NSApp.sendAction(action, to: firstResponder, from: self) }
        return super.performKeyEquivalent(with: event)
    }
}

private final class FirstClickHost<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
