import AppKit
import CheeksBar
import CheeksModel

extension AppCoordinator {
    func wireShelf() {
        shelfModel.onOpen = { [weak self] in self?.open($0) }
        shelfModel.isPointerBorrowed = { [weak self] in self?.tidy.isDragging ?? false }
        shelfModel.isSwitchedOff = { [weak self] in self?.tidy.isSwitchedOff($0) ?? false }
        shelfModel.onArrange = { [weak self] in self?.arrange($0) }
        shelfModel.onToggleTidy = { [weak self] in self?.toggleTidy() }
        shelfModel.onGrantPermission = { [weak self] in self?.askForPermission() }
        shelfModel.onOpenSettings = { [weak self] in self?.settings.show() }
        shelf.didClose = { [weak self] in
            Log.app.debug("Shelf closed")
            self?.updateHeartbeat()
        }
    }

    /// macOS may show its prompt only once, so after that the button leads to the list itself.
    private func askForPermission() {
        if hasAskedForPermission { AccessibilityPermission.openSystemSettings() } else { AccessibilityPermission.request() }
        hasAskedForPermission = true
    }

    func handle(_ click: StatusItemController.Click) {
        // Our own face is one of the things that get dragged.
        guard !tidy.isDragging else { return }
        switch click {
        case .toggleShelf: toggleShelf()
        case .toggleTidy: toggleTidy()
        case .menu:
            shelf.close()
            showMenu()
        }
    }

    // MARK: - Open and close

    /// The shelf never closes itself on a press on the face, so `isOpen` still holds when the click arrives.
    func toggleShelf() {
        if shelf.isOpen { shelf.close() } else { openShelf() }
    }

    /// Shows the last known icons at once, then corrects them.
    func openShelf() {
        guard !shelf.isOpen else { return }
        if !AccessibilityPermission.isGranted { shelfModel.phase = .needsPermission }
        let (anchor, screen) = shelfOrigin()
        guard let screen else { return }
        shelf.open(from: anchor, on: screen)
        Log.app.debug("Shelf opened")
        if let notice = waitingNotice {
            waitingNotice = nil
            shelfModel.showNotice(notice)
        }
        updateHeartbeat()
        Task { await refresh() }
    }

    /// Under the face; when macOS isn't drawing the face, under the right end of the bar.
    private func shelfOrigin() -> (CGRect, NSScreen?) {
        if let anchor = statusItem.anchor, let screen = statusItem.item.button?.window?.screen { return (anchor, screen) }
        guard let screen = NSScreen.screens.first else { return (.zero, nil) }
        let height = max(screen.frame.maxY - screen.visibleFrame.maxY, NSStatusBar.system.thickness)
        let width = StatusItemController.length
        return (CGRect(x: screen.frame.maxX - 2 * width, y: screen.frame.maxY - height, width: width, height: height), screen)
    }

    // MARK: - Opening an icon

    private func open(_ item: BarItem) {
        Task {
            var result = await opener.open(item)
            if result == .needsShowing, let owner = item.ownerID {
                let isBack = await tidy.lend(
                    owner, isBack: { bar in bar.items.contains { $0.id == item.id && $0.placement == .visible } }
                ) { result = await opener.open(item) }
                Log.tidy.info("Let an icon in to press it: \(isBack), \(result == .opened)")
            }
            switch result {
            case .opened: break
            case .gone, .needsShowing: say(tr("「\(item.name)」已離開選單列", "\(item.name) has left the menu bar"))
            case .notPermitted: openShelf()
            }
        }
    }

    /// The shelf is where Cheeks talks, so it opens to say something the user is waiting for.
    private func say(_ notice: String) {
        waitingNotice = notice
        if shelf.isOpen { shelf.close() }
        openShelf()
    }
}
