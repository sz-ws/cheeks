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

    func present() {
        // Not the newer activate(): macOS 27.3 refuses it for an app without a Dock icon,
        // and the window would open behind the others without the keyboard.
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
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
