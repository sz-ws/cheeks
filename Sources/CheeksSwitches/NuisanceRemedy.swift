// One entry per thing macOS puts in the menu bar that people want gone: from which version, whether this Mac still has
// what the remedy relies on, how to hide it, how to put it back. A new one gets a case in `Nuisance`, a class
// that conforms to this, and a line in `NuisanceHider`'s catalog.
import CheeksModel
import Foundation

struct SystemVersions {
    let since: OperatingSystemVersion
    /// The first version that no longer has it, once there is one.
    var until: OperatingSystemVersion?

    func contains(_ version: OperatingSystemVersion) -> Bool {
        func isBefore(_ a: OperatingSystemVersion, _ b: OperatingSystemVersion) -> Bool {
            (a.majorVersion, a.minorVersion, a.patchVersion) < (b.majorVersion, b.minorVersion, b.patchVersion)
        }
        return !isBefore(version, since) && until.map { isBefore(version, $0) } ?? true
    }
}

/// What a remedy has to know about the moment.
public struct HideRequest {
    /// The apps the user chose. Nothing is ever hidden for another.
    public var trusted: Set<String>
    /// Nil when it can't be told, which counts as somebody unknown.
    public var inUse: Set<String>?
    /// Whether the override icon is in the menu bar right now. Nil when nobody has just looked.
    public var isIconSeen: Bool?

    public init(trusted: Set<String>, inUse: Set<String>?, isIconSeen: Bool? = nil) {
        self.trusted = trusted
        self.inUse = inUse
        self.isIconSeen = isIconSeen
    }
}

/// What the user undid in System Settings. That settles it.
public enum UserWish: Equatable, Sendable {
    case shown(for: Set<String>)
    case shownForAll
}

@MainActor
protocol NuisanceRemedy: AnyObject {
    var nuisance: Nuisance { get }
    var versions: SystemVersions { get }
    /// Whether macOS still has what this relies on. Checked once, before anything is offered.
    var isSupported: Bool { get }
    /// Called again and again; writes nothing when everything is already so.
    func hide(_ request: HideRequest) throws(SwitchFailure) -> UserWish?
    /// What the user undid while Cheeks wasn't running, after a crash say. Only worth asking before `restore`.
    func undoneByUser() -> UserWish?
    /// Undoes what we did and nothing else. Synchronous: also called while the process is going away.
    func restore() throws(SwitchFailure)
    /// Nobody was looking for a while, and macOS may have drawn everything anew.
    func userReturned()
    /// For what goes wrong after `hide` has returned.
    var didFail: (SwitchFailure) -> Void { get set }
}
