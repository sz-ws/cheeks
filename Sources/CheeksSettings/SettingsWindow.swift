// The two windows. Content is built fresh on every show() and dropped on close,
// so nothing keeps polling and nothing shown is stale.
import AppKit
import CheeksModel
import SwiftUI

@MainActor
public final class SettingsWindowController {
    private let preferences: Preferences
    private let actions: SettingsActions
    private var window: PlainWindow?

    public init(preferences: Preferences, actions: SettingsActions) {
        self.preferences = preferences
        self.actions = actions
    }

    public func show() {
        let window = window ?? PlainWindow(
            title: tr("Cheeks 設定", "Cheeks Settings"),
            autosaveName: "CheeksSettings",
            content: SettingsView(preferences: preferences, actions: actions)
        ) { [weak self] in self?.window = nil }
        self.window = window
        window.present()
    }
}

/// First run: what Cheeks does, then the one permission, then done. Closes itself.
@MainActor
public final class WelcomeWindowController {
    private let preferences: Preferences
    private let actions: SettingsActions
    private let onFinish: () -> Void
    private var window: PlainWindow?

    public init(preferences: Preferences, actions: SettingsActions, onFinish: @escaping () -> Void) {
        self.preferences = preferences
        self.actions = actions
        self.onFinish = onFinish
    }

    public func show() {
        let window = window ?? PlainWindow(
            title: tr("歡迎使用 Cheeks", "Welcome to Cheeks"),
            autosaveName: "CheeksWelcome",
            content: WelcomeView(
                model: WelcomeModel(actions: actions, samples: BarSample.fromThisMac()),
                hotKey: preferences.hotKey
            ) { [weak self] in self?.window?.performClose(nil) }
        ) { [weak self] in self?.didClose() }
        self.window = window
        window.present()
    }

    /// Closing early is fine. It only counts as finished once Cheeks can do its job;
    /// otherwise the welcome comes back on the next launch.
    private func didClose() {
        window = nil
        guard actions.isPermissionGranted() else { return }
        preferences.hasFinishedWelcome = true
        onFinish()
    }
}

/// The update, from "is there one" to the restart. One window whose content follows the model.
@MainActor
public final class UpdateWindowController {
    private let model: UpdateModel
    private var window: PlainWindow?

    public init(model: UpdateModel) { self.model = model }

    public func show(activating: Bool) {
        let window = window ?? PlainWindow(
            title: tr("Cheeks 更新", "Cheeks Update"),
            autosaveName: "CheeksUpdate",
            content: UpdateView(model: model)
        ) { [weak self] in
            self?.window = nil
            self?.model.windowDidClose()
        }
        self.window = window
        window.present(activating: activating)
    }

    public func close() { window?.close() }

    /// The window as it looks now, as a PNG. Nil while it is closed.
    public func picture() -> Data? { window?.picture() }
}

/// A window without a visible title bar, for an app without a Dock icon or a main menu.
/// With no menu to carry them, ⌘W and Esc have to be handled here.
final class PlainWindow: NSWindow, NSWindowDelegate {
    private let didClose: () -> Void

    init(title: String, autosaveName: String, content: some View, didClose: @escaping () -> Void) {
        self.didClose = didClose
        super.init(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        let hosting = NSHostingController(rootView: content)
        hosting.sizingOptions = .preferredContentSize
        // The content lays itself out under the title bar; without this its height is added on top.
        hosting.safeAreaRegions = []
        contentViewController = hosting
        self.title = title
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        collectionBehavior = .moveToActiveSpace
        standardWindowButton(.miniaturizeButton)?.isHidden = true
        standardWindowButton(.zoomButton)?.isHidden = true
        delegate = self
        hosting.view.layoutSubtreeIfNeeded()
        setContentSize(hosting.view.fittingSize)
        if !setFrameUsingName(autosaveName) { center() }
        setFrameAutosaveName(autosaveName)
    }

    /// `activating: false` is for news nobody asked for: in view, without taking the keyboard from what is being typed.
    func present(activating: Bool = true) {
        guard activating else { return orderFrontRegardless() }
        // Not the newer activate(): macOS 27.3 refuses it for an app without a Dock icon,
        // and the window would open behind the others without the keyboard.
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
    }

    /// Drawn by the window itself, so it needs no permission to record the screen.
    func picture() -> Data? {
        guard let frame = contentView?.superview, let bitmap = frame.bitmapImageRepForCachingDisplay(in: frame.bounds) else { return nil }
        frame.cacheDisplay(in: frame.bounds, to: bitmap)
        return bitmap.representation(using: .png, properties: [:])
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           event.charactersIgnoringModifiers?.lowercased() == "w" {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func cancelOperation(_ sender: Any?) { performClose(sender) }

    func windowWillClose(_ notification: Notification) { didClose() }
}
