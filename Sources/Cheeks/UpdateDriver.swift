// Sparkle decides what happens next; this shows each step in Cheeks' own window and hands each answer back.
// Sparkle waits on a reply at most once per step, so every reply is taken out as it is used.
import AppKit
import CheeksModel
import CheeksSettings
import Sparkle

@MainActor
final class UpdateDriver: NSObject, SPUUserDriver {
    private let model: UpdateModel
    private let window: UpdateWindowController
    private var reply: ((SPUUserUpdateChoice) -> Void)?
    private var cancel: (() -> Void)?
    private var acknowledge: (() -> Void)?
    /// Said yes in this window already: the restart needs no second question.
    private var hasChosenToInstall = false
    /// The window was closed before Sparkle offered a way to cancel the download.
    private var cancelsDownloadAtStart = false
    /// Set when the "update" is only a page to read, which Sparkle can't install.
    private var pageToOpen: URL?
    /// See LaunchArguments.updateRehearsal.
    private let rehearsal: URL?

    init(currentVersion: String, rehearsal: URL? = nil) {
        self.rehearsal = rehearsal
        model = UpdateModel(currentVersion: currentVersion)
        window = UpdateWindowController(model: model)
        super.init()
        model.onAnswer = { [weak self] in self?.handle($0) }
    }

    // MARK: - Answers

    private func handle(_ answer: UpdateAnswer) {
        switch answer {
        case .install:
            guard let reply = take(&reply) else { return }
            if let pageToOpen {
                NSWorkspace.shared.open(pageToOpen)
                reply(.dismiss)
                window.close()
            } else {
                hasChosenToInstall = true
                // Shown before Sparkle is told, so the button answers at once and whatever Sparkle says next lands on top.
                show(model.offer?.isDownloaded == true ? .preparing : .downloading(received: 0, expected: 0))
                reply(.install)
            }
        case .later:
            if let reply = take(&reply) {
                hasChosenToInstall = false
                reply(.dismiss)
            }
            window.close()
        case .skip:
            take(&reply)?(.skip)
            window.close()
        case .cancel:
            if let cancel = take(&cancel) {
                hasChosenToInstall = false
                cancel()
            } else if hasChosenToInstall {
                // Closed in the moment between "Update" and the download starting: Sparkle can't be told yet.
                cancelsDownloadAtStart = true
            }
            window.close()
        case .acknowledge:
            take(&acknowledge)?()
            window.close()
        }
    }

    /// Nothing said in one update carries into the next.
    private func forgetAnswers() {
        hasChosenToInstall = false
        cancelsDownloadAtStart = false
    }

    private func show(_ phase: UpdatePhase) {
        model.show(phase)
        guard rehearsal != nil else { return }
        if case .downloading = phase, phase.fullness < 1 { return }
        print("update: \(phase)")
        fflush(stdout)
    }

    private func take<Reply>(_ reply: inout Reply?) -> Reply? {
        defer { reply = nil }
        return reply
    }

    // MARK: - Asking and finding

    /// Never asked: the app says in its README and Settings that it checks, and the switch is there.
    func show(_ request: SPUUpdatePermissionRequest, reply: @escaping (SUUpdatePermissionResponse) -> Void) {
        reply(SUUpdatePermissionResponse(automaticUpdateChecks: true, sendSystemProfile: false))
    }

    func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) {
        forgetAnswers()
        cancel = cancellation
        show(.checking)
        window.show(activating: true)
    }

    func showUpdateFound(with appcastItem: SUAppcastItem, state: SPUUserUpdateState, reply: @escaping (SPUUserUpdateChoice) -> Void) {
        forgetAnswers()
        cancel = nil
        self.reply = reply
        pageToOpen = appcastItem.isInformationOnlyUpdate ? appcastItem.infoURL : nil
        show(.found(UpdateOffer(
            version: appcastItem.displayVersionString,
            notes: UpdateNotes.pick(from: appcastItem.itemDescription, format: appcastItem.itemDescriptionFormat),
            isDownloaded: state.stage != .notDownloaded
        )))
        // Found by the daily check: in view, but the keyboard stays where it was.
        window.show(activating: state.userInitiated)
        if let rehearsal { acceptUnasked(savingPictureIn: rehearsal) }
    }

    private func acceptUnasked(savingPictureIn folder: URL) {
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? window.picture()?.write(to: folder.appending(path: "found.png"))
            handle(.install)
        }
    }

    /// The notes travel inside the feed, so there is nothing to fetch separately.
    func showUpdateReleaseNotes(with downloadData: SPUDownloadData) {}
    func showUpdateReleaseNotesFailedToDownloadWithError(_ error: any Error) {}

    func showUpdateNotFoundWithError(_ error: any Error, acknowledgement: @escaping () -> Void) {
        acknowledge = acknowledgement
        show(Self.isUpToDate(error) ? .upToDate : .failed(Self.message(error)))
        window.show(activating: true)
    }

    func showUpdaterError(_ error: any Error, acknowledgement: @escaping () -> Void) {
        forgetAnswers()
        acknowledge = acknowledgement
        reply = nil
        cancel = nil
        show(.failed(Self.message(error)))
        window.show(activating: false)
    }

    /// A newer version exists but this Mac can't run it: that is a reason to give, not "up to date".
    private static func isUpToDate(_ error: any Error) -> Bool {
        guard let raw = (error as NSError).userInfo[SPUNoUpdateFoundReasonKey] as? NSNumber,
              let reason = SPUNoUpdateFoundReason(rawValue: raw.int32Value) else { return true }
        switch reason {
        case .systemIsTooOld, .systemIsTooNew, .hardwareDoesNotSupportARM64: return false
        case .unknown, .onLatestVersion, .onNewerThanLatestVersion: return true
        @unknown default: return true
        }
    }

    private static func message(_ error: any Error) -> String {
        let error = error as NSError
        return [error.localizedDescription, error.localizedRecoverySuggestion].compactMap { $0 }.joined(separator: " ")
    }

    // MARK: - Fetching and installing

    func showDownloadInitiated(cancellation: @escaping () -> Void) {
        guard !cancelsDownloadAtStart else {
            forgetAnswers()
            cancellation()
            return
        }
        cancel = cancellation
        show(.downloading(received: 0, expected: 0))
    }

    func showDownloadDidReceiveExpectedContentLength(_ expectedContentLength: UInt64) {
        show(model.phase.expecting(expectedContentLength))
    }

    func showDownloadDidReceiveData(ofLength length: UInt64) {
        show(model.phase.receiving(length))
    }

    func showDownloadDidStartExtractingUpdate() {
        cancel = nil
        show(.preparing)
    }

    /// The cheeks are already full; unpacking a few megabytes takes a moment.
    func showExtractionReceivedProgress(_ progress: Double) {}

    func showReady(toInstallAndRelaunch reply: @escaping (SPUUserUpdateChoice) -> Void) {
        if hasChosenToInstall {
            show(.installing)
            reply(.install)
        } else {
            self.reply = reply
            show(.found(UpdateOffer(version: model.offer?.version ?? "", notes: model.offer?.notes, isDownloaded: true)))
            window.show(activating: false)
        }
    }

    func showInstallingUpdate(withApplicationTerminated applicationTerminated: Bool, retryTerminatingApplication: @escaping () -> Void) {
        show(.installing)
    }

    /// Cheeks has restarted by the time this could be shown, and being back is the message.
    func showUpdateInstalledAndRelaunched(_ relaunched: Bool, acknowledgement: @escaping () -> Void) {
        acknowledgement()
    }

    func dismissUpdateInstallation() {
        forgetAnswers()
        reply = nil
        cancel = nil
        acknowledge = nil
        window.close()
    }

    func showUpdateInFocus() {
        window.show(activating: true)
    }
}
