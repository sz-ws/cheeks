// The indicators macOS 27.3 added for apps that may control other apps, and what Settings shows about hiding them.
import Foundation
import Observation

/// Something macOS puts in the menu bar that can be hidden on request. Each has its own switch in Settings.
public enum Nuisance: String, CaseIterable, Sendable {
    /// The Live Activity beside the notch: “System & App Protection Override”.
    case overridePill
    /// The icon that stays in the menu bar once the Live Activity is gone.
    case overrideIcon
}

/// An app using the permission, or one the user has already chosen.
public struct OverrideApp: Identifiable, Hashable, Sendable {
    /// A bundle id, or the path of a program without one.
    public let id: String
    public let name: String
    public let url: URL?
    public let isInUse: Bool

    public init(id: String, name: String, url: URL?, isInUse: Bool) {
        self.id = id
        self.name = name
        self.url = url
        self.isInUse = isInUse
    }
}

public enum NuisanceProblem: Hashable, Sendable {
    case noAccess, unsupported, notSaved, ignored, notRestored
}

/// What Settings shows. The app fills it in.
@MainActor @Observable
public final class NuisanceModel {
    /// Empty where this macOS has none of them. Settings then leaves the section out.
    public var available: [Nuisance] = []
    public var apps: [OverrideApp] = []
    public var problems: [Nuisance: NuisanceProblem] = [:]
    /// Switched on, but still waiting for the user to pick a file.
    public var asking: Nuisance?

    public init() {}
}
