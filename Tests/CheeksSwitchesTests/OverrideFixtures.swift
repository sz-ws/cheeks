import CheeksModel
import Foundation
@testable import CheeksSwitches

@MainActor
final class FakeOverrideStore: OverrideStore {
    var use: Data?
    var hidden: [String]?
    var accepts = true
    var writes = 0
    var onWrite: () -> Void = {}
    init(hidden: [String]? = [], using ids: [String] = []) {
        self.hidden = hidden
        use = useData(ids)
    }
    func readUse() -> Data? { use }
    func readHidden() -> [String]? { hidden }
    func writeHidden(_ ids: [String]) -> Bool {
        writes += 1
        onWrite()
        if accepts { hidden = ids }
        return accepts
    }
}

/// Remembers every state the icon's switch went through.
@MainActor
final class FakeIconStore: SwitchStore {
    var data: Data?
    var accepts = true
    private(set) var history: [Bool] = []
    init(_ data: Data?) { self.data = data }
    func read() -> Data? { data }
    func write(_ data: Data) -> Bool {
        guard accepts else { return false }
        self.data = data
        if let isOn { history.append(isOn) }
        return true
    }
    var isOn: Bool? { data.flatMap { SwitchList($0) }?.apps.first { $0.id == OverrideIcon.owner }?.isOn }
}

/// The shape the accessibility agent writes on 27.4.
func useData(_ ids: [String], before: [String] = [], version: Int = 1) -> Data {
    let clients: [[String: Any]] = ids.map { id in
        ["client": ["identityKey": (id.hasPrefix("/") ? "path:" : "bundle:") + id, "displayName": "App \(id)", "bundlePath": "/Applications/\(id).app"], "taps": [], "approval": 0]
    }
    return try! PropertyListSerialization.data(fromPropertyList: ["version": version, "clients": clients, "usage": before.map { ["source": ["identityKey": $0]] }], format: .binary, options: 0)
}

func version(_ major: Int, _ minor: Int) -> OperatingSystemVersion { .init(majorVersion: major, minorVersion: minor, patchVersion: 0) }
