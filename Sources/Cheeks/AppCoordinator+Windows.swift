import AppKit
import CheeksBar
import CheeksModel
import CheeksSettings

extension AppCoordinator {
    var settingsActions: SettingsActions {
        var actions = SettingsActions()
        actions.isPermissionGranted = { AccessibilityPermission.isGranted }
        actions.requestPermission = { AccessibilityPermission.request() }
        actions.openSystemSettings = { AccessibilityPermission.openSystemSettings() }
        actions.launchesAtLogin = { LoginItem.isEnabled }
        actions.setLaunchesAtLogin = { try LoginItem.setEnabled($0) }
        // Only registers. The settings window also passes nil while recording, which must not be remembered.
        actions.setHotKey = { [weak self] in self?.hotKey.register($0) ?? false }
        actions.nameForID = { [weak self] id in self?.name(for: id) ?? id }
        if !nuisances.available.isEmpty { actions.nuisances = nuisanceActions }
        if let updates {
            actions.updates = UpdateActions(
                version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
                checksAutomatically: { updates.checksAutomatically },
                setChecksAutomatically: { updates.checksAutomatically = $0 }
            )
        }
        return actions
    }

    func showWelcome() {
        let window = WelcomeWindowController(preferences: preferences, actions: settingsActions) { [weak self] in
            self?.welcomeDidFinish()
        }
        welcome = window
        window.show()
    }

    private func welcomeDidFinish() {
        // Released on the next turn: this is called from inside the window being released.
        Task {
            welcome = nil
            updateHeartbeat()
            await refresh()
        }
    }

    func name(for id: String) -> String {
        if let name = names[id] { return name }
        // "bundle.id#detail" or "bundle.id@2" for apps with several icons.
        let bundleID = id.split(whereSeparator: { "#@".contains($0) }).first.map(String.init) ?? id
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return id }
        return FileManager.default.displayName(atPath: url.path).replacing(/\.app$/, with: "")
    }

    // MARK: - Right-click menu

    func showMenu() {
        let menu = NSMenu()
        menu.addItem(ActionItem(tr("設定…", "Settings…"), key: ",") { [weak self] in self?.settings.show() })
        let tidyItem = ActionItem(tr("整理選單列", "Tidy Menu Bar")) { [weak self] in self?.toggleTidy() }
        tidyItem.state = preferences.isTidy ? .on : .off
        menu.addItem(tidyItem)
        if let updates {
            menu.addItem(.separator())
            menu.addItem(ActionItem(tr("檢查更新…", "Check for Updates…")) { updates.check() })
        }
        menu.addItem(.separator())
        menu.addItem(ActionItem(tr("結束 Cheeks", "Quit Cheeks"), key: "q") { NSApp.terminate(nil) })
        let anchor = statusItem.anchor ?? CGRect(origin: NSEvent.mouseLocation, size: .zero)
        menu.popUp(positioning: nil, at: CGPoint(x: anchor.minX, y: anchor.minY - 2), in: nil)
    }
}

private final class ActionItem: NSMenuItem {
    private let run: () -> Void

    init(_ title: String, key: String = "", run: @escaping () -> Void) {
        self.run = run
        super.init(title: title, action: #selector(perform(_:)), keyEquivalent: key)
        target = self
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("not used") }

    @objc private func perform(_ sender: Any?) { run() }
}
