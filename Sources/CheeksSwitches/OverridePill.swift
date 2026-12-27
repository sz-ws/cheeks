// The Live Activity. System Settings › Privacy & Security › System & App Protection Override has a “Live Activity”
// switch for every app; this turns it off for the apps the user chose, and back on.
import CheeksModel
import Foundation

@MainActor
final class OverridePill: NuisanceRemedy {
    private static let notesKey = "hiddenOverrideActivities"

    let nuisance = Nuisance.overridePill
    let versions = SystemVersions(since: .init(majorVersion: 27, minorVersion: 3, patchVersion: 0))
    var didFail: (SwitchFailure) -> Void = { _ in }

    private let hasAccess: () -> Bool
    private let store: any OverrideStore
    private let notes: UserDefaults

    init(hasAccess: @escaping () -> Bool, store: any OverrideStore, notes: UserDefaults) {
        self.hasAccess = hasAccess
        self.store = store
        self.notes = notes
    }

    /// The functions System Settings itself uses for the switch. Never called, only looked up:
    /// a macOS without them has another way of keeping the list, or none.
    var isSupported: Bool {
        guard let library = dlopen("/usr/lib/libAccessibility.dylib", RTLD_LAZY) else { return false }
        defer { dlclose(library) }
        let functions: [String] = ["_AXAPIUsageLiveActivityHiddenForClient", "_AXAPIUsageSetLiveActivityHiddenForClient"]
        return functions.allSatisfy { dlsym(library, $0) != nil }
    }

    /// The apps whose switch we turned off, written down before it happens.
    private(set) var turnedOff: Set<String> {
        get { Set(notes.stringArray(forKey: Self.notesKey) ?? []) }
        set { notes.set(newValue.sorted(), forKey: Self.notesKey) }
    }

    func hide(_ request: HideRequest) throws(SwitchFailure) -> UserWish? {
        if request.trusted.isEmpty, turnedOff.isEmpty { return nil }
        let hidden = try read()
        // Off by us, on again now, and still chosen: only System Settings does that.
        let shownByUser = turnedOff.subtracting(hidden).intersection(request.trusted)
        try change(hidden, to: request.trusted.subtracting(shownByUser))
        return shownByUser.isEmpty ? nil : .shown(for: shownByUser)
    }

    func undoneByUser() -> UserWish? {
        guard !turnedOff.isEmpty, let hidden = try? read() else { return nil }
        let shown = turnedOff.subtracting(hidden)
        return shown.isEmpty ? nil : .shown(for: shown)
    }

    func restore() throws(SwitchFailure) {
        guard !turnedOff.isEmpty else { return }
        try change(try read(), to: [])
    }

    func userReturned() {}

    private func read() throws(SwitchFailure) -> [String] {
        guard hasAccess() else { throw .noAccess }
        guard let hidden = store.readHidden() else { throw .unreadable }
        return hidden
    }

    /// Apps the user hid in System Settings are in `hidden` but not in our notes, and stay as they are.
    private func change(_ hidden: [String], to wanted: Set<String>) throws(SwitchFailure) {
        let ours = turnedOff.intersection(hidden)
        let toHide = wanted.subtracting(hidden), toShow = ours.subtracting(wanted)
        let kept = ours.subtracting(toShow)
        guard !toHide.isEmpty || !toShow.isEmpty else {
            if turnedOff != kept { turnedOff = kept }
            return
        }
        turnedOff = ours.union(toHide)
        guard store.writeHidden(hidden.filter { !toShow.contains($0) } + toHide.sorted()),
              let now = store.readHidden(), toHide.isSubset(of: now), toShow.isDisjoint(with: now) else {
            turnedOff = ours
            throw .notSaved
        }
        turnedOff = kept.union(toHide)
    }
}
