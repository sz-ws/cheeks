// Notices when the bar may have changed. Event-driven; the only clock is the heartbeat,
// which exists only while there is a reason for one.
import AppKit
import CheeksModel

@MainActor
final class BarMonitor: NSObject {
    /// Called after things have calmed down, never in a burst.
    var onChange: () -> Void = {}
    var onHeartbeat: (Heartbeat) -> Void = { _ in }
    /// Someone is back in front of the menu bar.
    var onReturn: () -> Void = {}

    private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    private var runningApps: NSKeyValueObservation?
    private var pending: Task<Void, Never>?
    private var heartbeat: (kind: Heartbeat, task: Task<Void, Never>)?
    private var wantedHeartbeat: Heartbeat?
    private var away: Away = []

    func start() {
        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.didWakeNotification)
        watch(workspace, NSWorkspace.screensDidSleepNotification) { $0.leave(.displaysOff) }
        watch(workspace, NSWorkspace.screensDidWakeNotification) { $0.comeBack(from: .displaysOff) }
        // Not in the SDK, but posted since long before 27. Were they to stop, the heartbeat would only never pause.
        // Immediately, because Cheeks is hardly ever the active app, and macOS may hold these back for the others.
        let distributed = DistributedNotificationCenter.default()
        distributed.addObserver(self, selector: #selector(screenWasLocked), name: .init("com.apple.screenIsLocked"), object: nil, suspensionBehavior: .deliverImmediately)
        distributed.addObserver(self, selector: #selector(screenWasUnlocked), name: .init("com.apple.screenIsUnlocked"), object: nil, suspensionBehavior: .deliverImmediately)
        observe(workspace, NSWorkspace.activeSpaceDidChangeNotification)
        observe(.default, NSApplication.didChangeScreenParametersNotification)
        // didLaunchApplicationNotification skips menu-bar-only apps, the very ones that matter here.
        runningApps = NSWorkspace.shared.observe(\.runningApplications) { [weak self] _, _ in
            Task { @MainActor in self?.barMayHaveChanged() }
        }
    }

    func stop() {
        observers.forEach { $0.removeObserver($1) }
        observers = []
        DistributedNotificationCenter.default().removeObserver(self)
        runningApps = nil
        pending?.cancel()
        heartbeat?.task.cancel()
        heartbeat = nil
    }

    func setHeartbeat(_ kind: Heartbeat?) {
        wantedHeartbeat = kind
        beat(away.isEmpty ? kind : nil)
    }

    @objc private func screenWasLocked() { leave(.locked) }
    @objc private func screenWasUnlocked() { comeBack(from: .locked) }

    private func leave(_ reason: Away) {
        away.insert(reason)
        beat(nil)
    }

    private func comeBack(from reason: Away) {
        away.remove(reason)
        guard away.isEmpty else { return }
        beat(wantedHeartbeat)
        onReturn()
        barMayHaveChanged()
    }

    private func beat(_ kind: Heartbeat?) {
        guard kind != heartbeat?.kind else { return }
        heartbeat?.task.cancel()
        heartbeat = kind.map { kind in
            (kind, Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: kind.interval, tolerance: kind.interval / 4)
                    guard !Task.isCancelled else { return }
                    self?.onHeartbeat(kind)
                }
            })
        }
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name) {
        watch(center, name) { $0.barMayHaveChanged() }
    }

    private func watch(_ center: NotificationCenter, _ name: Notification.Name, _ react: @escaping @MainActor @Sendable (BarMonitor) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { react(self) } }
        }
        observers.append((center, token))
    }

    /// Reported twice: once when the burst ends, and once more for apps that add their icon late.
    func barMayHaveChanged() {
        pending?.cancel()
        pending = Task { [weak self] in
            for delay in [Duration.seconds(1), .seconds(4)] {
                try? await Task.sleep(for: delay, tolerance: .milliseconds(300))
                guard !Task.isCancelled else { return }
                self?.onChange()
            }
        }
    }
}
