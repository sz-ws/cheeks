// Takes apps out of the menu bar by turning off their switch in System Settings > Menu Bar, and puts them back.
// Every switch we turn off is written down first, so a crash leaves a note for the next launch. A switch the user
// turned off themselves is never in our notes, and so never turned on.
import Foundation

public enum SwitchFailure: Error, Equatable {
    /// The user hasn't picked the file, or the pick no longer works.
    case noAccess
    /// macOS keeps the list in a form we don't know.
    case unreadable
    case notSaved
    /// Saved, and macOS shows the icon all the same.
    case ignored
}

/// The icon owners that stay in the bar although they were meant to be out.
public struct StillIn: Equatable, Sendable {
    /// They have no switch, or share it with an icon that has to stay.
    public var unswitchable: Set<String> = []
    /// The user turned them back on in System Settings. That settles it.
    public var wantedByUser: Set<String> = []
    public init(unswitchable: Set<String> = [], wantedByUser: Set<String> = []) {
        self.unswitchable = unswitchable
        self.wantedByUser = wantedByUser
    }
}

@MainActor
public protocol IconSwitching: AnyObject {
    /// Makes these the only icon owners we keep out of the menu bar, synchronously.
    /// - Parameter spared: owners whose icons have to be in the bar.
    func keepOut(_ iconOwners: Set<String>, sparing spared: Set<String>) throws(SwitchFailure) -> StillIn
    /// For icons that ignore their switch: makes sure the switch is linked to them.
    /// - Returns: whether that changed anything.
    func link(_ iconOwners: Set<String>) -> Bool
}

@MainActor
public final class MenuBarSwitches: IconSwitching {
    private static let notesKey = "switchedOffApps"

    private let hasAccess: () -> Bool
    private let list: any SwitchStore
    private let notes: UserDefaults
    private let ownIDs: Set<String>

    public convenience init(file: SwitchFile, notes: UserDefaults = .standard) {
        self.init(hasAccess: { file.isOpen }, list: ControlCenterStore(), notes: notes, ownIDs: Set([Bundle.main.bundleIdentifier, Bundle.main.executablePath].compactMap(\.self)))
    }

    init(hasAccess: @escaping () -> Bool, list: any SwitchStore, notes: UserDefaults, ownIDs: Set<String> = []) {
        self.hasAccess = hasAccess
        self.list = list
        self.notes = notes
        self.ownIDs = ownIDs
    }

    /// The apps we have turned off, by the id their switch goes by.
    public private(set) var turnedOff: Set<String> {
        get { Set(notes.stringArray(forKey: Self.notesKey) ?? []) }
        set { notes.set(newValue.sorted(), forKey: Self.notesKey) }
    }

    /// Writes nothing when everything is already so.
    @discardableResult
    public func keepOut(_ iconOwners: Set<String>, sparing spared: Set<String> = []) throws(SwitchFailure) -> StillIn {
        // With nothing to do, a missing permission is nobody's problem.
        if iconOwners.isEmpty, turnedOff.isEmpty { return StillIn() }
        let current = try readList()
        let before = turnedOff
        let sparedIDs = Set(spared.compactMap { current.app(drawing: $0)?.id })
        let returned = turnedOnByUser(in: current)
        var wanted: Set<String> = [], stillIn = StillIn()
        for owner in iconOwners {
            // macOS files a program started from a terminal under the terminal's switch. Ours must stay on.
            // The override icon has rules of its own; see OverrideIcon.
            guard owner != OverrideIcon.owner, let app = current.app(drawing: owner), app.iconOwners.isDisjoint(with: ownIDs), !sparedIDs.contains(app.id) else {
                stillIn.unswitchable.insert(owner)
                continue
            }
            if returned.contains(app.id) { stillIn.wantedByUser.insert(owner) } else { wanted.insert(app.id) }
        }
        let toTurnOff = wanted.intersection(current.apps.filter(\.isOn).map(\.id))
        let toTurnOn = before.subtracting(wanted)

        let afterOff = current.switching(toTurnOff, on: false)
        let afterBoth = (afterOff ?? current).switching(toTurnOn, on: true)
        if let next = afterBoth ?? afterOff {
            turnedOff = before.union(toTurnOff)
            let saved = list.write(next.data) ? list.read().flatMap { SwitchList($0) } : nil
            guard let saved, saved.apps.allSatisfy({ !toTurnOff.contains($0.id) || !$0.isOn }),
                  saved.apps.allSatisfy({ !toTurnOn.contains($0.id) || $0.isOn }) else {
                // Only what is off now is ours to turn on later.
                if let now = list.read().flatMap({ SwitchList($0) }) {
                    turnedOff = turnedOff.intersection(now.apps.filter { !$0.isOn }.map(\.id))
                }
                throw .notSaved
            }
        }
        // Apps that have left the list for good need no note any more.
        turnedOff = before.union(toTurnOff).intersection(wanted)
        return stillIn
    }

    public func link(_ iconOwners: Set<String>) -> Bool {
        guard let next = (try? readList())?.linking(iconOwners), list.write(next.data) else { return false }
        return list.read().flatMap { SwitchList($0) }?.linking(iconOwners) == nil
    }

    /// An app we turned off that is on again. The user does that one at a time; several at once means Control Center
    /// saved over our change.
    private func turnedOnByUser(in list: SwitchList) -> Set<String> {
        let isOnAgain = Set(list.apps.filter { $0.isOn && turnedOff.contains($0.id) }.map(\.id))
        return isOnAgain.count == 1 ? isOnAgain : []
    }

    /// For `--dump`: every switch, and who else's icons it stands for.
    public func describe() -> String {
        guard let list = try? readList() else { return "Switches: no access" }
        let rows = list.apps.sorted { $0.id < $1.id }.map { app in
            let others = app.iconOwners == [app.id] ? [] : app.iconOwners.sorted()
            return "  \(app.isOn ? "on " : "off")\(turnedOff.contains(app.id) ? " by us" : "      ")  \(app.id)"
                + (others.isEmpty ? "" : "  for \(others.joined(separator: ", "))")
        }
        return (["Switches \(list.apps.count)"] + rows).joined(separator: "\n")
    }

    private func readList() throws(SwitchFailure) -> SwitchList {
        guard hasAccess() else { throw .noAccess }
        guard let data = list.read(), let current = SwitchList(data) else { throw .unreadable }
        return current
    }
}
