import CheeksModel
import Foundation
import Testing
@testable import CheeksSwitches

@MainActor
private final class FakeRemedy: NuisanceRemedy {
    let nuisance: Nuisance
    let versions = SystemVersions(since: version(27, 3), until: version(28, 0))
    var isSupported = true
    var didFail: (SwitchFailure) -> Void = { _ in }
    var requests: [HideRequest] = []
    var restores = 0
    var failure: SwitchFailure?
    /// How many times `restore` is refused before it works.
    var refusals = 0
    init(_ nuisance: Nuisance) { self.nuisance = nuisance }
    func hide(_ request: HideRequest) throws(SwitchFailure) -> UserWish? {
        if let failure { throw failure }
        requests.append(request)
        return nil
    }
    func undoneByUser() -> UserWish? { .shownForAll }
    func restore() throws(SwitchFailure) {
        if let failure { throw failure }
        if refusals > 0 {
            refusals -= 1
            throw .notSaved
        }
        restores += 1
    }
    func userReturned() {}
}

@MainActor struct NuisanceHiderTests {
    private let pill = FakeRemedy(.overridePill), icon = FakeRemedy(.overrideIcon)
    private func make(_ version: OperatingSystemVersion = version(27, 4), using ids: [String] = ["a"], hasAccess: Bool = true) -> NuisanceHider {
        NuisanceHider(catalog: [pill, icon], hasAccess: { hasAccess }, store: FakeOverrideStore(using: ids), version: version, pause: {})
    }

    @Test func offersOnlyWhatThisMacOSHas() {
        #expect(make(version(27, 2)).available.isEmpty)
        #expect(make(version(28, 0)).available.isEmpty)
        #expect(make(version(27, 3)).available == [.overridePill, .overrideIcon])
        icon.isSupported = false
        #expect(make().available == [.overridePill])
    }

    @Test func putsBackEvenWhatThisMacOSHasOutgrown() {
        icon.isSupported = false
        make(version(28, 0)).reset()
        #expect(pill.restores == 1 && icon.restores == 1)
    }

    @Test func triesAgainWhenMacOSWasSavingToo() {
        pill.refusals = 2
        icon.refusals = 3
        #expect(make().reset() == [.overrideIcon])
        #expect(pill.restores == 1)
    }

    @Test func eachHasItsOwnSwitch() {
        make().hide([.overrideIcon], trusted: ["a"], isIconSeen: true)
        #expect(pill.requests.isEmpty && pill.restores == 1)
        #expect(icon.requests.map(\.inUse) == [["a"]] && icon.restores == 0)
    }

    @Test func saysWhichOneFailed() {
        icon.failure = .notSaved
        let hider = make()
        var failures: [Nuisance] = []
        hider.didFail = { nuisance, _ in failures.append(nuisance) }
        hider.hide([.overridePill, .overrideIcon], trusted: [], isIconSeen: false)
        #expect(failures == [.overrideIcon])
        #expect(pill.requests.count == 1)
        #expect(hider.reset() == [.overrideIcon])
    }

    @Test func hidesNothingWithoutAccess() {
        let hider = make(hasAccess: false)
        var failure: SwitchFailure?
        hider.didFail = { failure = $1 }
        hider.hide([.overridePill], trusted: ["a"], isIconSeen: false)
        #expect(failure == .noAccess)
        #expect(pill.requests.isEmpty)
    }
}

struct OverrideUseTests {
    @Test func namesEveryAppOnceInTheFormOfTheSwitch() {
        let clients = OverrideUse.clients(in: useData(["com.a", "/opt/tool", "com.a"]))
        #expect(clients?.map(\.id) == ["com.a", "/opt/tool"])
        #expect(clients?.first?.name == "App com.a")
        #expect(OverrideUse.clients(in: useData([])) == [])
    }

    @Test func aNameGetsOneShortLine() throws {
        let client = ["client": ["identityKey": "bundle:a", "displayName": "Two\n\nlines " + String(repeating: "x", count: 500)]]
        let data = try PropertyListSerialization.data(fromPropertyList: ["version": 1, "clients": [client]] as [String: Any], format: .binary, options: 0)
        let name = try #require(OverrideUse.clients(in: data)?.first?.name)
        #expect(name.hasPrefix("Two lines x") && name.count == 60)
    }

    @Test func remembersWhoUsedItBeforeWithoutCountingThemAsUsingItNow() {
        let data = useData(["com.a"], before: ["bundle:com.a", "bundle:com.b", "bundle:com.b", "team:X"])
        #expect(OverrideUse.recent(in: data).map(\.id) == ["com.a", "com.b"])
        #expect(OverrideUse.clients(in: data)?.map(\.id) == ["com.a"])
        #expect(OverrideUse.recent(in: useData([], before: ["bundle:com.a"], version: 2)).isEmpty)
    }

    @Test func refusesAFormItDoesNotKnow() throws {
        #expect(OverrideUse.clients(in: useData(["a"], version: 2)) == nil)
        #expect(OverrideUse.clients(in: Data("nonsense".utf8)) == nil)
        let nameless: [String: Any] = ["version": 1, "clients": [["client": ["identityKey": "team:X"]]]]
        #expect(try OverrideUse.clients(in: PropertyListSerialization.data(fromPropertyList: nameless, format: .binary, options: 0)) == nil)
    }
}
