import Foundation
import Testing
@testable import CheeksModel

@MainActor
struct PreferencesTests {
    private func withStore(_ body: (UserDefaults) throws -> Void) throws {
        try body(ForgetfulDefaults())
    }

    @Test func firstLaunchDefaults() throws {
        try withStore { store in
            let preferences = Preferences(store: store)
            #expect(!preferences.isTidy)
            #expect(!preferences.hasFinishedWelcome)
            #expect(preferences.pinnedIDs.isEmpty && preferences.excludedIDs.isEmpty && preferences.order.isEmpty)
            #expect(preferences.hotKey == .standard)
            #expect(store.object(forKey: "hotKey") == nil)
        }
    }

    @Test func everythingSurvivesRelaunch() throws {
        try withStore { store in
            let before = Preferences(store: store)
            before.isTidy = true
            before.hasFinishedWelcome = true
            before.pinnedIDs = ["a", "b"]
            before.excludedIDs = ["c"]
            before.order = ["b", "a"]
            before.hiddenNuisances = [.overrideIcon]
            before.trustedOverrideIDs = ["a"]
            before.hotKey = HotKey(keyCode: 49, modifiers: 0x1000)
            let after = Preferences(store: store)
            #expect(after.isTidy)
            #expect(after.hasFinishedWelcome)
            #expect(after.pinnedIDs == ["a", "b"])
            #expect(after.excludedIDs == ["c"])
            #expect(after.order == ["b", "a"])
            #expect(after.hiddenNuisances == [.overrideIcon])
            #expect(after.trustedOverrideIDs == ["a"])
            #expect(after.hotKey == HotKey(keyCode: 49, modifiers: 0x1000))
        }
    }

    @Test func removedHotKeyStaysRemoved() throws {
        try withStore { store in
            Preferences(store: store).hotKey = nil
            #expect(store.data(forKey: "hotKey") != nil)
            #expect(Preferences(store: store).hotKey == nil)
        }
    }

    @Test func unreadableHotKeyFallsBackToStandard() throws {
        try withStore { store in
            store.set(Data("nonsense".utf8), forKey: "hotKey")
            #expect(Preferences(store: store).hotKey == .standard)
        }
    }
}
