import CheeksModel
import Foundation
import Testing
@testable import CheeksSwitches

@MainActor struct OverridePillTests {
    private let notes = ForgetfulDefaults()
    private let store = FakeOverrideStore(hidden: ["users"])
    private func make(hasAccess: Bool = true) -> OverridePill { OverridePill(hasAccess: { hasAccess }, store: store, notes: notes) }
    private func request(_ trusted: Set<String>) -> HideRequest { HideRequest(trusted: trusted, inUse: []) }

    @Test func hidesOnlyTheChosenAppsAndPutsThemBack() throws {
        let pill = make()
        #expect(try pill.hide(request(["b", "a"])) == nil)
        #expect(store.hidden == ["users", "a", "b"])
        #expect(try pill.hide(request(["b"])) == nil)
        #expect(store.hidden == ["users", "b"])
        try pill.restore()
        #expect(store.hidden == ["users"])
        #expect(pill.turnedOff.isEmpty)
    }

    @Test func neverShowsWhatTheUserHid() throws {
        let pill = make()
        _ = try pill.hide(request(["users"]))
        try pill.restore()
        #expect(store.hidden == ["users"])
        #expect(store.writes == 0)
    }

    @Test func writesNothingTwice() throws {
        let pill = make()
        _ = try pill.hide(request(["a"]))
        _ = try pill.hide(request(["a"]))
        #expect(store.writes == 1)
    }

    @Test func respectsSystemSettings() throws {
        let pill = make()
        _ = try pill.hide(request(["a", "b"]))
        store.hidden = ["users", "b"]
        #expect(try pill.hide(request(["a", "b"])) == .shown(for: ["a"]))
        #expect(store.hidden == ["users", "b"])
        #expect(pill.turnedOff == ["b"])
    }

    @Test func anotherLaunchCleansUpAfterACrash() throws {
        _ = try make().hide(request(["a"]))
        try make().restore()
        #expect(store.hidden == ["users"])
    }

    @Test func afterACrashSystemSettingsStillDecides() throws {
        _ = try make().hide(request(["a", "b"]))
        #expect(make().undoneByUser() == nil)
        store.hidden = ["users", "b"]
        #expect(make().undoneByUser() == .shown(for: ["a"]))
    }

    @Test func writesTheNoteFirstAndTakesItBackWhenRefused() throws {
        let pill = make()
        var noted: Set<String> = []
        store.onWrite = { noted = pill.turnedOff }
        store.accepts = false
        #expect(throws: SwitchFailure.notSaved) { try pill.hide(request(["a"])) }
        #expect(noted == ["a"])
        #expect(pill.turnedOff.isEmpty)
    }

    @Test func keepsTheNoteWhenItCannotPutBack() throws {
        let pill = make()
        _ = try pill.hide(request(["a"]))
        store.accepts = false
        #expect(throws: SwitchFailure.notSaved) { try pill.restore() }
        #expect(pill.turnedOff == ["a"])
    }

    @Test func leavesAnUnknownListAlone() {
        store.hidden = nil
        #expect(throws: SwitchFailure.unreadable) { try make().hide(request(["a"])) }
        #expect(throws: SwitchFailure.noAccess) { try make(hasAccess: false).hide(request(["a"])) }
        #expect(store.writes == 0)
    }
}
