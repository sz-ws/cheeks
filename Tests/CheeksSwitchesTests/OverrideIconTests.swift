import CheeksModel
import Foundation
import Testing
@testable import CheeksSwitches

@MainActor struct OverrideIconTests {
    private let notes = ForgetfulDefaults()
    private let store = FakeIconStore(listData([("a", true, ["a"])]))
    private func make() -> OverrideIcon { OverrideIcon(hasAccess: { true }, list: store, notes: notes, settle: {}) }
    private func request(inUse: Set<String>? = ["a"], isSeen: Bool? = false) -> HideRequest {
        HideRequest(trusted: ["a", "b"], inUse: inUse, isIconSeen: isSeen)
    }

    @Test func goesFromOnToOffEvenWithoutASwitchOfItsOwn() async throws {
        let icon = make()
        _ = try icon.hide(request())
        await icon.finish()
        #expect(store.history == [true, false])
        #expect(icon.isTurnedOff)
        try icon.restore()
        #expect(store.isOn == true)
        #expect(!icon.isTurnedOff)
    }

    @Test func staysWhileAnUnknownAppUsesThePermission() async throws {
        let icon = make()
        for inUse in [["a", "stranger"], nil] as [Set<String>?] {
            _ = try icon.hide(request())
            await icon.finish()
            #expect(store.isOn == false)
            _ = try icon.hide(request(inUse: inUse))
            #expect(store.isOn == true)
        }
    }

    @Test func aStrangerArrivingMidwayWins() async throws {
        let icon = make()
        _ = try icon.hide(request())
        _ = try icon.hide(request(inUse: ["stranger"]))
        await Task.yield()
        #expect(store.isOn == true)
        #expect(!icon.isTurnedOff)
    }

    @Test func flipsAgainOnlyWhenTheIconIsBack() async throws {
        let icon = make()
        _ = try icon.hide(request())
        await icon.finish()
        _ = try icon.hide(request())
        await icon.finish()
        #expect(store.history == [true, false])
        _ = try icon.hide(request(isSeen: true))
        await icon.finish()
        #expect(store.history == [true, false, true, false])
    }

    @Test func withoutAFreshLookNothingCounts() async throws {
        let icon = make()
        for _ in 0..<5 {
            #expect(try icon.hide(request(isSeen: nil)) == nil)
            await icon.finish()
        }
        #expect(store.history == [true, false])
    }

    @Test func givesUpUntilTheUserReturns() async throws {
        let icon = make()
        for _ in 0..<3 {
            _ = try icon.hide(request(isSeen: true))
            await icon.finish()
        }
        #expect(throws: SwitchFailure.ignored) { try icon.hide(request(isSeen: true)) }
        icon.userReturned()
        #expect(try icon.hide(request(isSeen: true)) == nil)
        await icon.finish()
        #expect(store.isOn == false)
    }

    @Test func respectsSystemSettings() async throws {
        let icon = make()
        _ = try icon.hide(request())
        await icon.finish()
        store.data = SwitchList(store.data!)?.switching([OverrideIcon.owner], on: true)?.data
        #expect(try icon.hide(request()) == .shownForAll)
        #expect(store.isOn == true)
    }

    @Test func afterACrashSystemSettingsStillDecides() async throws {
        let icon = make()
        _ = try icon.hide(request())
        await icon.finish()
        #expect(make().undoneByUser() == nil)
        store.data = SwitchList(store.data!)?.switching([OverrideIcon.owner], on: true)?.data
        #expect(make().undoneByUser() == .shownForAll)
    }

    @Test func leavesARecordItDoesNotKnowAlone() throws {
        let location: [String: Any] = ["bundle": ["_0": OverrideIcon.owner]]
        let known = try #require(PropertyListSerialization.propertyList(from: listData([("a", true, ["a"])]), format: nil) as? [Any])
        let data = try PropertyListSerialization.data(fromPropertyList: known + [location, ["location": location]], format: .binary, options: 0)
        store.data = data
        #expect(throws: SwitchFailure.unreadable) { try make().hide(request()) }
        #expect(store.data == data)
    }

    @Test func neverTurnsOnWhatTheUserTurnedOff() async throws {
        store.data = listData([(OverrideIcon.owner, false, [OverrideIcon.owner])])
        let icon = make()
        _ = try icon.hide(request())
        await icon.finish()
        try icon.restore()
        #expect(store.isOn == false)
    }

    @Test func aRefusalOnTheWayOffIsReported() async throws {
        let icon = make()
        var failure: SwitchFailure?
        icon.didFail = { failure = $0 }
        _ = try icon.hide(request())
        store.accepts = false
        await icon.finish()
        #expect(failure == .notSaved)
        #expect(!icon.isTurnedOff)
    }

    @Test func tidyingNeverTouchesIt() throws {
        store.data = listData([("a", true, ["a"]), (OverrideIcon.owner, true, [OverrideIcon.owner])])
        let switches = MenuBarSwitches(hasAccess: { true }, list: store, notes: notes)
        #expect(try switches.keepOut(["a", OverrideIcon.owner]) == StillIn(unswitchable: [OverrideIcon.owner]))
        #expect(store.isOn == true)
    }
}
