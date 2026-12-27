// `preferences.hiddenNuisances` and `trustedOverrideIDs` are the only truth; what is hidden follows from here.
import AppKit
import CheeksModel
import CheeksSettings
import CheeksSwitches
import Observation

extension AppCoordinator {
    func startNuisances() {
        // Also after a crash, or in a macOS that has outgrown them: whatever the last session hid comes back first.
        for (nuisance, wish) in nuisances.undoneByUser() { userWished(nuisance, wish) }
        let stillHidden = nuisances.reset()
        nuisanceModel.available = nuisances.available
        for nuisance in stillHidden {
            Log.nuisances.error("\(nuisance.rawValue, privacy: .public) is still hidden")
            nuisanceModel.problems[nuisance] = .notRestored
        }
        guard !nuisances.available.isEmpty else { return }
        nuisances.didFail = { [weak self] in self?.nuisanceDidFail($0, $1) }
        nuisances.userWished = { [weak self] in self?.userWished($0, $1) }
        nuisanceFollower = Task { [weak self, preferences] in
            for await _ in Observations({ [preferences.hiddenNuisances.map(\.rawValue).sorted(), preferences.trustedOverrideIDs] }) {
                self?.updateNuisances()
                self?.updateHeartbeat()
            }
        }
    }

    /// - Parameter bar: only one that was read just now. An older one would show an icon that has long left.
    func updateNuisances(after bar: BarSnapshot? = nil) {
        guard !nuisances.available.isEmpty else { return }
        // In full screen there is no bar, which says nothing about its icons.
        let isIconSeen = bar.flatMap { bar in
            bar.items.isEmpty ? nil : bar.items.contains { $0.bundleID == NuisanceHider.iconOwner && $0.placement == .visible }
        }
        nuisances.hide(preferences.hiddenNuisances, trusted: Set(preferences.trustedOverrideIDs), isIconSeen: isIconSeen)
        refreshNuisanceApps()
    }

    var nuisanceActions: NuisanceActions {
        NuisanceActions(
            model: nuisanceModel,
            setHidden: { [weak self] in self?.setNuisance($0, isHidden: $1) },
            refresh: { [weak self] in self?.refreshNuisanceApps() }
        )
    }

    // MARK: - On and off

    private func setNuisance(_ nuisance: Nuisance, isHidden: Bool) {
        nuisanceModel.problems[nuisance] = nil
        guard isHidden else {
            preferences.hiddenNuisances.remove(nuisance)
            return
        }
        guard nuisanceModel.asking == nil else { return }
        nuisanceModel.asking = nuisance
        Task {
            defer { nuisanceModel.asking = nil }
            for place in NuisanceHider.places(for: nuisance) {
                let file = place.name == accessibilityFile.place.name ? accessibilityFile : switchFile
                guard !file.isOpen else { continue }
                guard await askUser(for: file, message: message(for: file)) else {
                    nuisanceModel.problems[nuisance] = .noAccess
                    return
                }
            }
            preferences.hiddenNuisances.insert(nuisance)
        }
    }

    private func message(for file: SwitchFile) -> String {
        let name = file.place.name
        return file === accessibilityFile
            ? tr("選取「\(name)」。Cheeks 藉此得知哪些 App 正在使用權限，並切換其「即時動態」。權限僅限這個檔案。",
                 "Select “\(name)”. Cheeks uses it to see which apps are using the permission, and to turn their Live Activity off and on. Access covers this one file.")
            : tr("選取「\(name)」。Cheeks 藉此收起選單列圖示。權限僅限這個檔案。",
                 "Select “\(name)”. Cheeks uses it to take the icon out of the menu bar. Access covers this one file.")
    }

    // MARK: - What comes back

    /// A switch that does nothing shouldn't say it is on.
    private func nuisanceDidFail(_ nuisance: Nuisance, _ failure: SwitchFailure) {
        let wasHiding = preferences.hiddenNuisances.contains(nuisance)
        let problem: NuisanceProblem = switch failure {
        case _ where !wasHiding: .notRestored
        case .noAccess: .noAccess
        case .unreadable: .unsupported
        case .notSaved: .notSaved
        case .ignored: .ignored
        }
        guard nuisanceModel.problems[nuisance] != problem || wasHiding else { return }
        Log.nuisances.notice("\(nuisance.rawValue, privacy: .public): \(String(describing: failure), privacy: .public)")
        nuisanceModel.problems[nuisance] = problem
        if wasHiding { preferences.hiddenNuisances.remove(nuisance) }
    }

    private func userWished(_ nuisance: Nuisance, _ wish: UserWish) {
        switch wish {
        case .shown(let ids): preferences.trustedOverrideIDs.removeAll(where: ids.contains)
        case .shownForAll: preferences.hiddenNuisances.remove(nuisance)
        }
    }

    // MARK: - The list in Settings

    private func refreshNuisanceApps() {
        let clients = nuisances.clients() ?? []
        // Whoever used it before will again, so they can be chosen before they do.
        let known = clients + nuisances.recentClients().filter { recent in !clients.contains { $0.id == recent.id } }
        let using = known.map { client in
            OverrideApp(id: client.id, name: client.name, url: client.path.map { URL(filePath: $0) }, isInUse: clients.contains { $0.id == client.id })
        }
        let others = preferences.trustedOverrideIDs.filter { id in !known.contains { $0.id == id } }.map { id in
            let url = id.hasPrefix("/") ? URL(filePath: id) : NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
            return OverrideApp(id: id, name: name(for: id), url: url, isInUse: false)
        }
        let apps = (using + others).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        if nuisanceModel.apps != apps { nuisanceModel.apps = apps }
    }
}
