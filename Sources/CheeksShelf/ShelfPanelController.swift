// Opens and closes the shelf. `isOpen` is the intent, not the animation: it flips the moment either is asked for,
// and an opening that interrupts a closing carries on from wherever the region is.
import AppKit
import CheeksModel
import SwiftUI

@MainActor
public final class ShelfPanelController {
    /// Accurate at mouse-down: a click on the face never closes the shelf by itself, so the app can simply toggle.
    public private(set) var isOpen = false
    public var didClose: () -> Void = {}

    private let session: ShelfSession
    private lazy var panel = ShelfPanel(session: session)
    private var anchor = CGRect.zero
    private var closing: Task<Void, Never>?
    private var clickMonitor: Any?
    private var observers: [(NotificationCenter, any NSObjectProtocol)] = []

    public init(model: ShelfModel) {
        session = ShelfSession(model: model)
        session.onClose = { [weak self] in self?.close() }
        session.onChoose = { [weak self] item in self?.close { model.onOpen(item) } }
    }

    /// anchor: the Cheeks glyph in AppKit screen coordinates (bottom-left origin). The shelf grows out of it.
    public func open(from anchor: CGRect, on screen: NSScreen) {
        guard !isOpen else { return }
        isOpen = true
        closing?.cancel()
        closing = nil
        self.anchor = anchor
        session.anchorX = anchor.midX - screen.frame.minX
        session.screenSize = screen.frame.size
        session.begin()

        panel.setFrame(frame(on: screen), display: false)
        panel.contentView?.layoutSubtreeIfNeeded()
        panel.makeKeyAndOrderFront(nil)
        watchForDismissal()
        withAnimation(ShelfMotion.open) { session.isRevealed = true }
    }

    public func close() { close(then: {}) }

    private func close(then finish: @escaping () -> Void) {
        guard isOpen else { return }
        isOpen = false
        stopWatching()
        withAnimation(ShelfMotion.close) { session.isRevealed = false }
        closing = Task { [weak self] in
            try? await Task.sleep(for: .seconds(ShelfMotion.closeDuration))
            guard !Task.isCancelled, let self else { return }
            // Ordering out is what hands the keyboard back to the app in front.
            panel.orderOut(nil)
            session.reset()
            closing = nil
            finish()
        }
        didClose()
    }

    /// The full width of the screen, from the bar's lower edge down. Clicks on its empty parts pass through.
    private func frame(on screen: NSScreen) -> CGRect {
        let reserved = screen.frame.maxY - screen.visibleFrame.maxY
        let barHeight = reserved > 0 ? reserved : max(screen.safeAreaInsets.top, NSStatusBar.system.thickness)
        let height = screen.frame.height * ShelfMetrics.maxHeightShare + ShelfMetrics.shadowRoom
        return CGRect(x: screen.frame.minX, y: screen.frame.maxY - barHeight - height, width: screen.frame.width, height: height)
    }

    // MARK: - Dismissal

    private func watchForDismissal() {
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismissUnlessOnFace() }
        }
        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.didActivateApplicationNotification) { controller in
            // At launch, Cheeks' own activation can land just after the shelf opens.
            if NSWorkspace.shared.frontmostApplication != .current { controller.close() }
        }
        observe(workspace, NSWorkspace.activeSpaceDidChangeNotification) { $0.close() }
        observe(.default, NSApplication.didChangeScreenParametersNotification) { $0.close() }
        observe(.default, NSWindow.didResignKeyNotification, object: panel) { $0.dismissUnlessOnFace() }
    }

    /// Closing here on a click on the face would make the app's own toggle open the shelf again.
    private func dismissUnlessOnFace() {
        // The drags that rearrange the bar are clicks outside the shelf too.
        guard !session.model.isPointerBorrowed() else { return }
        let isClick = NSEvent.pressedMouseButtons != 0
        guard !(isClick && anchor.insetBy(dx: -8, dy: -8).contains(NSEvent.mouseLocation)) else { return }
        close()
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, object: AnyObject? = nil, _ action: @escaping @MainActor (ShelfPanelController) -> Void) {
        let token = center.addObserver(forName: name, object: object, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        }
        observers.append((center, token))
    }

    private func stopWatching() {
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        clickMonitor = nil
        observers.forEach { $0.0.removeObserver($0.1) }
        observers = []
    }
}
