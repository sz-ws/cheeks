// Owns every part and is the only place where they meet. The shelf, tidying and windows each have an extension.
import AppKit
import CheeksBar
import CheeksModel
import CheeksSettings
import CheeksShelf
import CheeksSwitches
import CheeksTidy

@MainActor
final class AppCoordinator {
    let preferences: Preferences
    let shelfModel: ShelfModel
    let shelf: ShelfPanelController
    let statusItem = StatusItemController()
    let switchFile = SwitchFile()
    let switches: MenuBarSwitches
    let tidy: TidyController
    let accessibilityFile = SwitchFile(.accessibility)
    let nuisances: NuisanceHider
    let nuisanceModel = NuisanceModel()
    let hotKey = GlobalHotKey()
    let monitor = BarMonitor()
    let reader = BarReader()
    let opener = BarOpener()
    /// Nil where there is nothing to update from: a development build, or the self-check.
    let updates: Updates?

    lazy var settings = SettingsWindowController(preferences: preferences, actions: settingsActions)
    var welcome: WelcomeWindowController?

    /// Names of icons seen since launch, for the ones that have since left.
    var names: [String: String] = [:]
    private var ledger = ReadLedger()
    private var latest = BarSnapshot.empty
    /// Said the next time the shelf opens, because nobody sees a notice in a closed shelf.
    var waitingNotice: String?
    /// Set on the first real read, so nothing waits on a permission that may never come.
    private var tidyFollower: Task<Void, Never>?
    var nuisanceFollower: Task<Void, Never>?
    var isTidyStarted = false
    /// Tidying as the last session did, which nobody asked for just now.
    var isRestoringTidy = false
    var isAskingForSwitchFile = false
    var hasAskedForPermission = false
    /// What tidying last acted on. A different bar is a reason to wake it.
    var barSeenByTidy: BarSnapshot?
    private var tasks: [Task<Void, Never>] = []

    init(preferences: Preferences, updates: Updates? = nil) {
        self.preferences = preferences
        self.updates = updates
        shelfModel = ShelfModel(preferences: preferences)
        shelf = ShelfPanelController(model: shelfModel)
        switches = MenuBarSwitches(file: switchFile)
        tidy = TidyController(switches: switches)
        nuisances = NuisanceHider(menuBar: switchFile, accessibility: accessibilityFile)
    }

    func start() {
        wireShelf()
        wireTidy()
        putBackLeftovers()
        startNuisances()
        statusItem.onClick = { [weak self] in self?.handle($0) }
        hotKey.onPress = { [weak self] in self?.toggleShelf() }
        if !hotKey.register(preferences.hotKey) { Log.app.notice("The saved shortcut is taken") }
        monitor.onChange = { [weak self] in self?.barMayHaveChanged() }
        monitor.onReturn = { [weak self] in self?.nuisances.userReturned() }
        monitor.onHeartbeat = { [weak self] in self?.beat($0) }
        monitor.start()
        listenForSecondLaunch()
        shelfModel.phase = AccessibilityPermission.isGranted ? .loading : .needsPermission
        tasks.append(Task { await self.refresh() })
        if !preferences.hasFinishedWelcome { showWelcome() }
        updateHeartbeat()
    }

    /// Synchronous: called while the process is going away.
    func stop() {
        tasks.forEach { $0.cancel() }
        tidyFollower?.cancel()
        nuisanceFollower?.cancel()
        monitor.stop()
        hotKey.unregister()
        tidy.reset()
        if !nuisances.reset().isEmpty { Log.nuisances.error("Something is still hidden") }
    }

    // MARK: - Reading

    /// The one way the bar gets read. Returns the newest bar known, which is another read's if that one started later
    /// and finished first. Empty when there is no bar to read.
    @discardableResult
    func refresh() async -> BarSnapshot {
        guard AccessibilityPermission.isGranted else {
            shelfModel.phase = .needsPermission
            updateHeartbeat()
            return .empty
        }
        let ticket = ledger.begin()
        let snapshot = await reader.read()
        guard ledger.accept(ticket) else { return latest }
        latest = snapshot
        show(snapshot)
        return snapshot
    }

    private func show(_ snapshot: BarSnapshot) {
        let wasWaitingForPermission = shelfModel.phase == .needsPermission
        // In full screen there is no bar to read, but its icons are still worth showing.
        let isBarGone = snapshot.items.isEmpty && snapshot.ownFrame == nil
        if !isBarGone, shelfModel.snapshot != snapshot { shelfModel.snapshot = snapshot }
        if shelfModel.phase != .ready { shelfModel.phase = .ready }
        for item in snapshot.items { names[item.id] = item.name }
        statusItem.setFullness(Fullness.of(tuckedCount: shelfModel.snapshot.items.count { $0.placement == .tucked }))
        if tidyFollower == nil {
            tidyFollower = Task { await followTidyPreference() }
        } else if wasWaitingForPermission, isTidyStarted {
            tidy.barDidChange()
        }
        updateHeartbeat()
    }

    private func barMayHaveChanged() {
        Task {
            updateNuisances(after: await refresh())
            if isTidyStarted { tidy.barDidChange() }
        }
    }

    private func beat(_ heartbeat: Heartbeat) {
        switch heartbeat {
        case .permission:
            updateNuisances()
            guard AccessibilityPermission.isGranted else { return }
            Task { await refresh() }
        case .upkeep:
            Task {
                let bar = await refresh()
                updateNuisances(after: bar)
                if isTidyStarted, AccessibilityPermission.isGranted, bar != barSeenByTidy { tidy.barDidChange() }
            }
        }
    }

    func updateHeartbeat() {
        monitor.setHeartbeat(.needed(
            isPermitted: AccessibilityPermission.isGranted,
            // The welcome window watches for the permission itself and reports when it's done.
            isAskingForPermission: shelf.isOpen,
            isTidy: preferences.isTidy,
            hidesNuisances: !preferences.hiddenNuisances.isEmpty
        ))
    }

    private func listenForSecondLaunch() {
        tasks.append(Task { [weak self] in
            for await _ in DistributedNotificationCenter.default().notifications(named: InstanceLock.openShelfNotification).map({ _ in }) {
                self?.openShelf()
            }
        })
    }
}
