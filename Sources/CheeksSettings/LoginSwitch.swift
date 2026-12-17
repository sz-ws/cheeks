// "Open at login". macOS owns the truth, so a refusal puts the switch back and says why.
import Observation

@MainActor @Observable
final class LoginSwitch {
    private(set) var isOn: Bool
    private(set) var problem: String?
    @ObservationIgnored private let actions: SettingsActions

    init(actions: SettingsActions) {
        self.actions = actions
        isOn = actions.launchesAtLogin()
    }

    /// The user can also change it in System Settings while this window is open.
    func refresh() { isOn = actions.launchesAtLogin() }

    func set(_ wanted: Bool) {
        isOn = wanted
        do {
            try actions.setLaunchesAtLogin(wanted)
            problem = nil
        } catch {
            problem = error.localizedDescription
            // On the next turn: changed back within this one, the switch would never be seen to move.
            Task { refresh() }
        }
    }
}
