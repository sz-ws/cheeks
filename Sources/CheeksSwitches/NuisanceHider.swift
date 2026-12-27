// Keeps hidden what the user wants hidden, and only while that is safe to do.
import CheeksModel
import Foundation

@MainActor
public final class NuisanceHider {
    /// Bundle id of whoever draws the override icon.
    public static let iconOwner = OverrideIcon.owner
    private static let resetTries = 3

    /// The ones this macOS has, in the order Settings lists them.
    public var available: [Nuisance] { offered.map(\.nuisance) }
    public var didFail: (Nuisance, SwitchFailure) -> Void = { _, _ in }
    /// The user undid something in System Settings, so the setting has to follow.
    public var userWished: (Nuisance, UserWish) -> Void = { _, _ in }

    /// All of them, because a macOS update may leave something hidden by a remedy it no longer supports.
    private let catalog: [any NuisanceRemedy]
    private let offered: [any NuisanceRemedy]
    private let hasAccess: () -> Bool
    private let store: any OverrideStore
    private let pause: () -> Void

    public convenience init(menuBar: SwitchFile, accessibility: SwitchFile, notes: UserDefaults = .standard) {
        let store = AccessibilityStore()
        self.init(
            catalog: [
                OverridePill(hasAccess: { accessibility.isOpen }, store: store, notes: notes),
                OverrideIcon(hasAccess: { menuBar.isOpen }, list: ControlCenterStore(), notes: notes),
            ],
            hasAccess: { accessibility.isOpen }, store: store, version: ProcessInfo.processInfo.operatingSystemVersion
        )
    }

    init(
        catalog: [any NuisanceRemedy], hasAccess: @escaping () -> Bool, store: any OverrideStore, version: OperatingSystemVersion,
        pause: @escaping () -> Void = { Thread.sleep(forTimeInterval: 0.1) }
    ) {
        self.catalog = catalog
        offered = catalog.filter { $0.versions.contains(version) && $0.isSupported }
        self.hasAccess = hasAccess
        self.store = store
        self.pause = pause
        for remedy in catalog {
            remedy.didFail = { [weak self] in self?.didFail(remedy.nuisance, $0) }
        }
    }

    /// The files a nuisance needs before it can be hidden. Who is using the permission decides in every case.
    public static func places(for nuisance: Nuisance) -> [SwitchFile.Place] {
        switch nuisance {
        case .overridePill: [.accessibility]
        case .overrideIcon: [.accessibility, .menuBar]
        }
    }

    /// Nil when it can't be told.
    public func clients() -> [OverrideClient]? {
        guard hasAccess(), let data = store.readUse() else { return nil }
        return OverrideUse.clients(in: data)
    }

    /// Everyone who has used the permission since login, also those not using it now.
    public func recentClients() -> [OverrideClient] {
        guard hasAccess(), let data = store.readUse() else { return [] }
        return OverrideUse.recent(in: data)
    }

    /// Makes these the only ones hidden.
    public func hide(_ wanted: Set<Nuisance>, trusted: Set<String>, isIconSeen: Bool? = nil) {
        let inUse = wanted.isEmpty ? nil : clients().map { Set($0.map(\.id)) }
        let request = HideRequest(trusted: trusted, inUse: inUse, isIconSeen: isIconSeen)
        for remedy in offered {
            do throws(SwitchFailure) {
                guard wanted.contains(remedy.nuisance) else {
                    try remedy.restore()
                    continue
                }
                guard hasAccess() else { throw .noAccess }
                if let wish = try remedy.hide(request) { userWished(remedy.nuisance, wish) }
            } catch {
                didFail(remedy.nuisance, error)
            }
        }
    }

    public func userReturned() { offered.forEach { $0.userReturned() } }

    /// What the user undid in System Settings while Cheeks wasn't running. `reset` forgets it, so ask first.
    public func undoneByUser() -> [(Nuisance, UserWish)] {
        catalog.compactMap { remedy in remedy.undoneByUser().map { (remedy.nuisance, $0) } }
    }

    /// Everything back as it was.
    /// - Returns: what could not be put back.
    @discardableResult
    public func reset() -> [Nuisance] {
        catalog.filter { !putBack($0, tries: Self.resetTries) }.map(\.nuisance)
    }

    /// macOS may be saving the same file at this very moment, and at quitting there is no later.
    private func putBack(_ remedy: any NuisanceRemedy, tries: Int) -> Bool {
        do throws(SwitchFailure) {
            try remedy.restore()
            return true
        } catch {
            guard error == .notSaved, tries > 1 else { return false }
            pause()
            return putBack(remedy, tries: tries - 1)
        }
    }
}
