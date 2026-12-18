import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let arguments: LaunchArguments
    private var coordinator: AppCoordinator?
    private var signalSources: [DispatchSourceSignal] = []

    init(arguments: LaunchArguments) { self.arguments = arguments }

    func applicationDidFinishLaunching(_ notification: Notification) {
        handleSignals()
        if case .selfCheck(let png, let tidy) = arguments.command {
            let coordinator = AppCoordinator(preferences: SelfCheck.throwawayPreferences())
            self.coordinator = coordinator
            coordinator.start()
            SelfCheck.run(coordinator, png: png, tidy: tidy)
        } else {
            let coordinator = AppCoordinator(preferences: .init(), updates: Updates(rehearsal: arguments.updateRehearsal))
            self.coordinator = coordinator
            coordinator.start()
        }
    }

    /// Opening Cheeks again from Finder or Spotlight lands here, not in a second process.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        coordinator?.openShelf()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        coordinator?.stop()
    }

    /// `kill` and Ctrl-C skip applicationWillTerminate, which would leave icons out of the bar until the next launch.
    private func handleSignals() {
        signalSources = [SIGTERM, SIGINT, SIGHUP].map { number in
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler { [weak self] in
                MainActor.assumeIsolated {
                    self?.coordinator?.stop()
                    exit(EXIT_SUCCESS)
                }
            }
            source.resume()
            return source
        }
    }
}
