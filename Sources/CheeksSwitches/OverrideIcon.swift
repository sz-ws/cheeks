// The icon that takes the Live Activity's place. macOS offers no switch for it, but the agent that draws it answers to
// the same list as every other icon. Two things set it apart. It stands for all apps at once, so it may only go while
// everyone using the permission is an app the user chose. And it comes back by itself, after the Mac was locked
// for one, and then leaves only when its switch goes from on to off again.
import CheeksModel
import Foundation

@MainActor
final class OverrideIcon: NuisanceRemedy {
    static let owner = "com.apple.accessibility.AXVisualSupportAgent"
    private static let agentPath = "/System/Library/PrivateFrameworks/UniversalAccess.framework/Versions/A/Resources/AXVisualSupportAgent.app"
    private static let noteKey = "switchedOffOverrideIcon"
    /// More than this, and macOS has made up its mind.
    private static let maximumTries = 3

    let nuisance = Nuisance.overrideIcon
    let versions = SystemVersions(since: .init(majorVersion: 27, minorVersion: 3, patchVersion: 0))
    /// The agent that draws the icon is where 27.4 has it.
    var isSupported: Bool { FileManager.default.fileExists(atPath: Self.agentPath) }
    var didFail: (SwitchFailure) -> Void = { _ in }

    private let hasAccess: () -> Bool
    private let list: any SwitchStore
    private let notes: UserDefaults
    /// Long enough for macOS to see the switch on before it goes off.
    private let settle: () async -> Void
    private var turningOff: Task<Void, Never>?
    private var tries = 0

    init(
        hasAccess: @escaping () -> Bool, list: any SwitchStore, notes: UserDefaults,
        settle: @escaping () async -> Void = { try? await Task.sleep(for: .milliseconds(400)) }
    ) {
        self.hasAccess = hasAccess
        self.list = list
        self.notes = notes
        self.settle = settle
    }

    private(set) var isTurnedOff: Bool {
        get { notes.bool(forKey: Self.noteKey) }
        set { notes.set(newValue, forKey: Self.noteKey) }
    }

    func hide(_ request: HideRequest) throws(SwitchFailure) -> UserWish? {
        guard let inUse = request.inUse, inUse.isSubset(of: request.trusted) else {
            try restore()
            return nil
        }
        guard turningOff == nil else { return nil }
        let current = try read()
        let isOn = current.apps.first { $0.id == Self.owner }?.isOn
        if isTurnedOff {
            if isOn == true {
                isTurnedOff = false
                return .shownForAll
            }
            guard let isSeen = request.isIconSeen else { return nil }
            guard isSeen else {
                tries = 0
                return nil
            }
            guard tries < Self.maximumTries else { throw .ignored }
        } else if isOn == false {
            // Off, and not by us.
            return nil
        }
        tries += 1
        if isOn == nil {
            // No switch, and none can be added: a record is there, but not in the form we know.
            guard let added = current.adding(Self.owner) else { throw .unreadable }
            try write(added, isOn: true)
        } else if let on = current.switching([Self.owner], on: true) {
            try write(on, isOn: true)
        }
        turnOffSoon()
        return nil
    }

    func undoneByUser() -> UserWish? {
        guard isTurnedOff, let current = try? read() else { return nil }
        return current.apps.first { $0.id == Self.owner }?.isOn == true ? .shownForAll : nil
    }

    func restore() throws(SwitchFailure) {
        turningOff?.cancel()
        turningOff = nil
        tries = 0
        guard isTurnedOff else { return }
        if let on = try read().switching([Self.owner], on: true) { try write(on, isOn: true) }
        isTurnedOff = false
    }

    func userReturned() { tries = 0 }

    /// For tests.
    func finish() async { await turningOff?.value }

    private func turnOffSoon() {
        turningOff = Task { [weak self, settle] in
            await settle()
            // Cancelled means restored meanwhile, and that has the last word.
            guard !Task.isCancelled, let self else { return }
            turningOff = nil
            do throws(SwitchFailure) { try turnOff() } catch { didFail(error) }
        }
    }

    private func turnOff() throws(SwitchFailure) {
        guard let off = try read().switching([Self.owner], on: false) else { return }
        isTurnedOff = true
        do throws(SwitchFailure) { try write(off, isOn: false) } catch {
            isTurnedOff = false
            throw error
        }
    }

    private func read() throws(SwitchFailure) -> SwitchList {
        guard hasAccess() else { throw .noAccess }
        guard let data = list.read(), let current = SwitchList(data) else { throw .unreadable }
        return current
    }

    private func write(_ next: SwitchList, isOn: Bool) throws(SwitchFailure) {
        guard list.write(next.data), let saved = list.read().flatMap({ SwitchList($0) }),
              saved.apps.first(where: { $0.id == Self.owner })?.isOn == isOn else { throw .notSaved }
    }
}
