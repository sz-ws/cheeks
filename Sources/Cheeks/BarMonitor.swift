// Notices when the bar may have changed. Event-driven; the only clock is the heartbeat,
// which exists only while there is a reason for one.
import AppKit
import CheeksModel

@MainActor
final class BarMonitor {
    /// Called after things have calmed down, never in a burst.
    var onChange: () -> Void = {}
    var onHeartbeat: (Heartbeat) -> Void = { _ in }

    private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    private var runningApps: NSKeyValueObservation?
    private var pending: Task<Void, Never>?
    private var heartbeat: (kind: Heartbeat, task: Task<Void, Never>)?

    func start() {
        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.didWakeNotification)
        observe(workspace, NSWorkspace.screensDidWakeNotification)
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
        runningApps = nil
        pending?.cancel()
        heartbeat?.task.cancel()
        heartbeat = nil
    }

    func setHeartbeat(_ kind: Heartbeat?) {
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
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.barMayHaveChanged() }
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
