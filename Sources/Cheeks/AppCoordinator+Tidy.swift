// `preferences.isTidy` is the only truth. Every switch flips it, and the bar follows from here.
import CheeksBar
import CheeksModel
import CheeksSwitches
import CheeksTidy
import Observation

extension AppCoordinator {
    func wireTidy() {
        tidy.readBar = { [weak self] in
            guard let self else { return .empty }
            let bar = await refresh()
            barSeenByTidy = bar
            return bar
        }
        tidy.shown = { [preferences] in preferences.barIDs }
        tidy.willHide = { [reader] in reader.setHiddenOwners($0) }
        tidy.setOverflowOpen = { BarOverflow.setOpen($0) }
        tidy.didFail = { [weak self] in self?.tidyDidFail($0) }
        tidy.couldNotPutBack = { [weak self] _ in
            Log.tidy.error("Some icons are still switched off")
            self?.mention(tr("部分圖示未能放回，可在「系統設定 › 選單列」開啟", "Some icons didn’t come back. Turn them on in System Settings › Menu Bar"))
        }
        tidy.wereTurnedOn = { [weak self] owners in
            guard let self else { return }
            let ids = shelfModel.snapshot.items.filter { $0.ownerID.map(owners.contains) ?? false }.map(\.id)
            preferences.barIDs += ids.filter { !self.preferences.barIDs.contains($0) }
        }
        tidy.didArrange = { [weak self] in self?.didArrange($0, $1) }
        tidy.didSettle = { [weak self] bar in
            guard let self else { return }
            isRestoringTidy = false
            preferences.barIDs = bar.rememberedBar(after: preferences.barIDs)
        }
        statusItem.showTidy(preferences.isTidy)
    }

    /// After a crash some icons are still out. Back they go, so every one of them is seen before the bar is tidied again.
    func putBackLeftovers() {
        guard !switches.turnedOff.isEmpty else { return }
        do throws(SwitchFailure) {
            try switches.keepOut([])
            Log.tidy.notice("Put back icons left out by the last session")
        } catch {
            tidy.couldNotPutBack(error)
        }
    }

    // MARK: - On and off

    func toggleTidy() {
        guard AccessibilityPermission.isGranted else {
            openShelf()
            return
        }
        preferences.isTidy.toggle()
    }

    func followTidyPreference() async {
        isRestoringTidy = preferences.isTidy
        await waitForStableBar()
        isTidyStarted = true
        for await isTidy in Observations({ [preferences] in preferences.isTidy }) {
            Log.tidy.info("Tidy: \(isTidy)")
            statusItem.showTidy(isTidy)
            if isTidy, preferences.barIDs.isEmpty { preferences.barIDs = shelfModel.snapshot.barBesideCheeks }
            tidy.setTidy(isTidy)
            // Nobody else reads the bar once everything is back.
            if !isTidy { monitor.barMayHaveChanged() }
            updateHeartbeat()
        }
    }

    /// Only a launch with tidy already on has to wait: at login the other icons are still arriving.
    private func waitForStableBar() async {
        var gate = StabilityGate()
        for _ in 0..<20 where preferences.isTidy && !Task.isCancelled {
            if await gate.isStable(after: refresh()) { return }
            try? await Task.sleep(for: .seconds(1.5))
        }
    }

    private func tidyDidFail(_ failure: SwitchFailure) {
        Log.tidy.notice("Tidying stopped: \(String(describing: failure))")
        preferences.isTidy = false
        // Nobody asked just now, so no panel jumps up at login.
        let isUnattended = isRestoringTidy
        isRestoringTidy = false
        explain(failure, isUnattended: isUnattended) { [weak self] in self?.preferences.isTidy = true }
    }

    // MARK: - Rearranging

    func arrange(_ order: BarOrder) {
        if order.foldsTheRest {
            preferences.barIDs = shelfModel.snapshot.placingAbsent(from: preferences.barIDs, among: order.shown)
        }
        tidy.arrange(order)
    }

    private func didArrange(_ outcome: ArrangeOutcome, _ order: BarOrder) {
        Log.tidy.info("Arranged: \(outcome == .done)")
        switch outcome {
        case .done, .cancelled: break
        case .failed(let id):
            let name = id.flatMap { names[$0] }
            mention(name.map { tr("無法移動「\($0)」", "Couldn’t move \($0)") } ?? tr("無法調整選單列", "Couldn’t rearrange the menu bar"))
        case .userIsBusy: mention(tr("滑鼠一直在動，未調整順序", "The mouse kept moving, so the order wasn’t changed"))
        case .blocked(let failure):
            preferences.isTidy = false
            explain(failure) { [weak self] in self?.arrange(order) }
        }
        // Icons the user put in the bar are on their own there only while the rest is kept out.
        if tidy.isOn { preferences.isTidy = true }
        Task {
            await refresh()
            // A newer order reports for itself.
            if !tidy.isArranging { shelfModel.finishArranging() }
        }
    }

    // MARK: - Telling the user

    private func explain(_ failure: SwitchFailure, isUnattended: Bool = false, retry: @escaping () -> Void) {
        switch failure {
        case .noAccess where isUnattended:
            mention(tr("整理選單列需要重新授權，請再開啟一次", "Tidying needs your permission again. Turn it back on"))
        case .noAccess: askForSwitchFile(then: retry)
        case .unreadable:
            mention(tr("這個 macOS 版本的選單列設定無法使用，已停止整理", "Cheeks can’t use this macOS version’s menu bar settings, so tidying is off"))
        case .notSaved, .ignored:
            mention(tr("macOS 未接受變更，已停止整理", "macOS didn’t accept the change, so tidying is off"))
        }
    }

    private func askForSwitchFile(then retry: @escaping () -> Void) {
        guard !isAskingForSwitchFile else { return }
        isAskingForSwitchFile = true
        shelf.close()
        Task {
            defer { isAskingForSwitchFile = false }
            let isGranted = await askUser(for: switchFile, message: tr(
                "選取「\(switchFile.place.name)」。Cheeks 藉此切換「系統設定 › 選單列」的開關，收起圖示。權限僅限這個檔案。",
                "Select “\(switchFile.place.name)”. Cheeks uses it to turn icons off and on, as System Settings › Menu Bar does. Access covers this one file."))
            if isGranted { retry() } else { mention(tr("尚未授權，選單列維持原狀", "Without access, the menu bar stays as it was")) }
        }
    }

    /// Asks until the right file is picked. False when the user would rather not.
    func askUser(for file: SwitchFile, message: String) async -> Bool {
        let name = file.place.name
        var message = message
        while true {
            switch await file.askUser(message: message, prompt: tr("允許", "Allow")) {
            case .granted: return true
            case .wrongFile: message = tr("檔案不符。請選取「\(name)」。", "That’s a different file. Select “\(name)”.")
            case .cancelled: return false
            }
        }
    }

    /// Nobody is waiting for this, so it doesn't open the shelf.
    private func mention(_ notice: String) {
        if shelf.isOpen { shelfModel.showNotice(notice) } else { waitingNotice = notice }
    }
}
