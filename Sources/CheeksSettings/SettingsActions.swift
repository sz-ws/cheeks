// What the two windows need from the rest of the app, as closures.
// The windows write Preferences themselves; these only talk to macOS.
import CheeksModel

@MainActor
public struct SettingsActions {
    public var isPermissionGranted: () -> Bool = { false }
    public var requestPermission: () -> Void = {}
    public var openSystemSettings: () -> Void = {}
    public var launchesAtLogin: () -> Bool = { false }
    /// Throws when macOS refuses; the view shows it and the switch goes back.
    public var setLaunchesAtLogin: (Bool) throws -> Void = { _ in }
    /// Registers the shortcut, replacing the previous one. Returns false when another app already owns it.
    /// Called with nil while the user is recording, so the old shortcut doesn't fire as they press it.
    public var setHotKey: (HotKey?) -> Bool = { _ in true }
    /// Names for ids in Preferences.excludedIDs, so they can be brought back.
    public var nameForID: (String) -> String = { $0 }
    /// Nil in a build that can't update itself. Settings then leaves the row out.
    public var updates: UpdateActions?
    /// Nil where macOS has nothing of the kind to hide.
    public var nuisances: NuisanceActions?
    public init() {}
}

@MainActor
public struct NuisanceActions {
    public let model: NuisanceModel
    /// May ask the user for a file first, and leave the switch off when they decline.
    public let setHidden: (Nuisance, Bool) -> Void
    /// Looks again at who is using the permission.
    public let refresh: () -> Void

    public init(model: NuisanceModel, setHidden: @escaping (Nuisance, Bool) -> Void, refresh: @escaping () -> Void) {
        self.model = model
        self.setHidden = setHidden
        self.refresh = refresh
    }
}

@MainActor
public struct UpdateActions {
    /// The version running now, as people read it: "0.1.0".
    public let version: String
    public let checksAutomatically: () -> Bool
    public let setChecksAutomatically: (Bool) -> Void

    public init(version: String, checksAutomatically: @escaping () -> Bool, setChecksAutomatically: @escaping (Bool) -> Void) {
        self.version = version
        self.checksAutomatically = checksAutomatically
        self.setChecksAutomatically = setChecksAutomatically
    }
}
