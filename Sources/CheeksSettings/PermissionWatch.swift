// macOS sends no notification when the permission changes, so it has to be asked about.
// Shared by both windows: whether Cheeks is allowed, and whether the user was already asked.
import CheeksModel
import Observation

@MainActor @Observable
final class PermissionWatch {
    private(set) var isGranted: Bool
    private(set) var hasAsked = false
    @ObservationIgnored private let actions: SettingsActions

    init(actions: SettingsActions) {
        self.actions = actions
        isGranted = actions.isPermissionGranted()
    }

    /// The first press brings up macOS's own prompt, which also puts Cheeks in the list.
    /// The prompt is easy to dismiss, so every later press opens the list itself.
    func ask() {
        if hasAsked { actions.openSystemSettings() } else { actions.requestPermission() }
        hasAsked = true
    }

    var buttonTitle: String {
        hasAsked ? tr("打開系統設定", "Open System Settings") : tr("允許…", "Allow…")
    }

    /// Returns once granted, or when the surrounding task is cancelled.
    func waitUntilGranted() async {
        while !isGranted, !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            isGranted = actions.isPermissionGranted()
        }
    }

    // The name macOS 27.3 gives the pane, in both languages. The button opens it directly,
    // so the sentence still works if a later version renames it.
    static let paneName = tr("覆蓋系統與App防護", "System & App Protection Override")
}
