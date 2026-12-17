// Two aids for checking Cheeks from a terminal: print what it reads, and drive the real app once.
import AppKit
import CheeksBar
import CheeksModel
import CheeksSwitches

enum DebugDump {
    @MainActor static func run() async {
        guard AccessibilityPermission.isGranted else {
            print("Accessibility permission: missing")
            return
        }
        print(describe(await BarReader().read()))
        print(MenuBarSwitches(file: SwitchFile()).describe())
    }

    static func describe(_ snapshot: BarSnapshot) -> String {
        let summary = "icons \(snapshot.items.count), tucked \(snapshot.items.count { $0.placement == .tucked })"
            + ", own \(describe(snapshot.ownFrame)), chevron \(describe(snapshot.overflowFrame)), leading limit \(snapshot.leadingLimit)"
        let rows = snapshot.items.map { item in
            "  \(item.placement == .tucked ? "tucked " : "visible") \(describe(item.frame))  \(item.name)  [\(item.id)]"
        }
        return ([summary] + rows).joined(separator: "\n")
    }

    static func describe(_ frame: CGRect?) -> String {
        frame.map { "\(Int($0.minX))+\(Int($0.width))" } ?? "none"
    }
}

@MainActor
enum SelfCheck {
    /// A check must not depend on, or change, what the user has set.
    static func throwawayPreferences() -> Preferences {
        let preferences = Preferences(store: ForgetfulDefaults())
        preferences.hasFinishedWelcome = true
        preferences.hotKey = nil
        return preferences
    }

    static func run(_ coordinator: AppCoordinator, png: URL, tidy: Bool) {
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            await report("at rest", coordinator)
            coordinator.toggleShelf()
            try? await Task.sleep(for: .seconds(1.5))
            print("shelf open: \(coordinator.shelf.isOpen)")
            print(saveShelf(to: png) ? "saved \(png.path)" : "could not save the shelf")
            coordinator.toggleShelf()
            try? await Task.sleep(for: .seconds(0.6))
            print("shelf open: \(coordinator.shelf.isOpen)")
            if tidy { await checkTidy(coordinator) }
            NSApp.terminate(nil)
        }
    }

    private static func checkTidy(_ coordinator: AppCoordinator) async {
        coordinator.toggleTidy()
        try? await Task.sleep(for: .seconds(6))
        await report("tidy on (\(coordinator.preferences.isTidy))", coordinator)
        if coordinator.preferences.isTidy { coordinator.toggleTidy() }
        try? await Task.sleep(for: .seconds(3))
        await report("tidy off", coordinator)
    }

    private static func report(_ moment: String, _ coordinator: AppCoordinator) async {
        let snapshot = await coordinator.refresh()
        let window = coordinator.statusItem.item.button?.window?.frame
        print("\(moment): window \(DebugDump.describe(window)), in shelf \(coordinator.shelfModel.snapshot.items.count), anchor \(DebugDump.describe(coordinator.statusItem.anchor)), length \(coordinator.statusItem.item.length)")
        print(DebugDump.describe(snapshot))
    }

    private static func saveShelf(to url: URL) -> Bool {
        guard let view = NSApp.windows.first(where: { $0 is NSPanel && $0.isVisible })?.contentView,
              let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return false }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let data = bitmap.representation(using: .png, properties: [:]) else { return false }
        return (try? data.write(to: url)) != nil
    }
}
