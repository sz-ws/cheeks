// Everything Cheeks remembers between launches. Item ids are stored, never pids or frames.
import Foundation
import Observation

public struct HotKey: Codable, Hashable, Sendable {
    public var keyCode: UInt32
    /// Carbon modifier mask (cmdKey, optionKey, controlKey, shiftKey).
    public var modifiers: UInt32
    public init(keyCode: UInt32, modifiers: UInt32) { self.keyCode = keyCode; self.modifiers = modifiers }
    /// ⌥⌘B
    public static let standard = HotKey(keyCode: 11, modifiers: 0x0100 | 0x0800)
}

@MainActor @Observable
public final class Preferences {
    /// Whether every icon not in `barIDs` is kept out of the menu bar.
    public var isTidy: Bool { didSet { store.set(isTidy, forKey: "isTidy") } }
    public var pinnedIDs: [String] { didSet { store.set(pinnedIDs, forKey: "pinnedIDs") } }
    /// Items the user chose not to see in the shelf.
    public var excludedIDs: [String] { didSet { store.set(excludedIDs, forKey: "excludedIDs") } }
    /// The user's manual order. Ids missing here come after, in menu bar order.
    public var order: [String] { didSet { store.set(order, forKey: "order") } }
    /// Nil means the user removed the shortcut.
    public var hotKey: HotKey? { didSet { store.set(try? JSONEncoder().encode(hotKey), forKey: "hotKey") } }
    /// The icons that stay in the menu bar when it is tidy, left to right.
    public var barIDs: [String] { didSet { if barIDs != oldValue { store.set(barIDs, forKey: "barIDs") } } }
    /// What macOS puts in the menu bar that the user wants gone.
    public var hiddenNuisances: Set<Nuisance> { didSet { store.set(hiddenNuisances.map(\.rawValue).sorted(), forKey: "hiddenNuisances") } }
    /// The only apps it is hidden for. An app that isn't here is always announced.
    public var trustedOverrideIDs: [String] { didSet { store.set(trustedOverrideIDs, forKey: "trustedOverrideIDs") } }
    public var hasFinishedWelcome: Bool { didSet { store.set(hasFinishedWelcome, forKey: "hasFinishedWelcome") } }

    @ObservationIgnored private let store: UserDefaults

    public init(store: UserDefaults = .standard) {
        self.store = store
        isTidy = store.bool(forKey: "isTidy")
        pinnedIDs = store.stringArray(forKey: "pinnedIDs") ?? []
        excludedIDs = store.stringArray(forKey: "excludedIDs") ?? []
        order = store.stringArray(forKey: "order") ?? []
        barIDs = store.stringArray(forKey: "barIDs") ?? []
        hiddenNuisances = Set((store.stringArray(forKey: "hiddenNuisances") ?? []).compactMap(Nuisance.init))
        trustedOverrideIDs = store.stringArray(forKey: "trustedOverrideIDs") ?? []
        hasFinishedWelcome = store.bool(forKey: "hasFinishedWelcome")
        if let data = store.data(forKey: "hotKey") {
            // "null" is a removed shortcut; anything unreadable is treated as never set.
            // Through the backing property: `hotKey =` would run didSet here and save the default as a choice.
            do { _hotKey = try JSONDecoder().decode(HotKey?.self, from: data) } catch { _hotKey = .standard }
        } else {
            _hotKey = .standard
        }
    }
}
