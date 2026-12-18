// Sparkle, behind one door. Nil in a build that names no feed, so a development build never replaces itself.
import AppKit
import CheeksModel
import Sparkle

@MainActor
final class Updates {
    private let updater: SPUUpdater
    /// Sparkle holds it weakly.
    private let driver: UpdateDriver

    init?(bundle: Bundle = .main, rehearsal: URL? = nil) {
        guard UpdateFeed.isConfigured(bundle.infoDictionary ?? [:]) else { return nil }
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        driver = UpdateDriver(currentVersion: version, rehearsal: rehearsal)
        updater = SPUUpdater(hostBundle: bundle, applicationBundle: bundle, userDriver: driver, delegate: nil)
        do {
            try updater.start()
        } catch {
            Log.app.error("The updater did not start: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    /// Sparkle keeps this in the app's defaults itself.
    var checksAutomatically: Bool {
        get { updater.automaticallyChecksForUpdates }
        set { updater.automaticallyChecksForUpdates = newValue }
    }

    /// Asked for by hand: the window answers either way, and a check already under way comes to the front.
    func check() { updater.checkForUpdates() }
}
