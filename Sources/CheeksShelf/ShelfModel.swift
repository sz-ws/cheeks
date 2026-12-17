// What the app tells the shelf, and what the shelf asks of the app.
import Accessibility
import AppKit
import CheeksModel
import Observation

@MainActor @Observable
public final class ShelfModel {
    public enum Phase: Equatable { case needsPermission, loading, ready }
    public var phase: Phase = .loading
    public var snapshot: BarSnapshot = .empty
    public let preferences: Preferences
    /// Called after the shelf has left the screen and given up the keyboard, so the menu that opens gets both.
    @ObservationIgnored public var onOpen: (BarItem) -> Void = { _ in }
    @ObservationIgnored public var onToggleTidy: () -> Void = {}
    @ObservationIgnored public var onGrantPermission: () -> Void = {}
    @ObservationIgnored public var onOpenSettings: () -> Void = {}

    /// Make the menu bar look like this. The app answers with `finishArranging`.
    @ObservationIgnored public var onArrange: (BarOrder) -> Void = { _ in }

    /// Whether the app is moving the mouse itself right now, so a click isn't the user's.
    @ObservationIgnored public var isPointerBorrowed: () -> Bool = { false }

    /// The bar the user asked for, shown at once while the real one catches up.
    private(set) var pendingBar: [String]?
    public var isArranging: Bool { pendingBar != nil }

    private(set) var notice: String?
    @ObservationIgnored private var pendingFoldsTheRest = false
    /// Whether macOS was told to leave this owner's icons out; supplied by the app.
    @ObservationIgnored public var isSwitchedOff: (String) -> Bool = { _ in false }
    /// The icon just tucked away, until the real bar shows whether it left.
    @ObservationIgnored private var leavingID: String?
    @ObservationIgnored private var noticeTimer: Task<Void, Never>?

    public init(preferences: Preferences) { self.preferences = preferences }

    /// One quiet line in the shelf, e.g. when an icon has gone. Clears itself.
    public func showNotice(_ text: String) {
        notice = text
        AccessibilityNotification.Announcement(text).post()
        noticeTimer?.cancel()
        noticeTimer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self?.notice = nil
        }
    }

    var arrangement: ShelfArrangement {
        ShelfArrangement(items: snapshot.items, pinned: preferences.pinnedIDs, order: preferences.order, excluded: preferences.excludedIDs, pendingBar: pendingBar)
    }

    /// - Returns: false when the icons don't fit, and nothing was asked for.
    func arrangeBar(_ ids: [String], moved id: String? = nil) -> Bool {
        let before = arrangement.visible.map(\.id)
        guard ids != before else { return true }
        let isSameIcons = Set(ids) == Set(before)
        if ids.contains(where: { !before.contains($0) }), !snapshot.hasRoom(for: ids) {
            showNotice(tr("選單列放不下了，先收起一個圖示", "The menu bar is full. Tuck an icon away first"))
            return false
        }
        // An order still being followed may have folded or unfolded icons of its own, which must not be forgotten.
        let foldsTheRest = !isSameIcons || preferences.isTidy || pendingFoldsTheRest
        pendingFoldsTheRest = foldsTheRest
        pendingBar = ids
        leavingID = id.flatMap { ids.contains($0) ? nil : $0 }
        // An icon that should be out but hasn't left yet isn't one the user chose, unless they just moved it.
        let chosen = ids.filter { $0 == id || !isOverdue($0) }
        onArrange(BarOrder(shown: chosen, foldsTheRest: foldsTheRest))
        return true
    }

    private func isOverdue(_ id: String) -> Bool {
        guard let item = snapshot.items.first(where: { $0.id == id }), let owner = item.ownerID else { return false }
        return item.placement == .visible && isSwitchedOff(owner)
    }

    /// The real bar is the truth again.
    public func finishArranging() {
        pendingBar = nil
        pendingFoldsTheRest = false
        defer { leavingID = nil }
        if preferences.isTidy, notice == nil, let item = snapshot.items.first(where: { $0.id == leavingID }), item.placement == .visible {
            showNotice(item.ownerID.map(isSwitchedOff) ?? false
                ? tr("macOS 未能收起「\(item.name)」", "macOS kept \(item.name) in the menu bar")
                : tr("macOS 未提供「\(item.name)」的開關，無法收起", "macOS has no switch for \(item.name), so it stays"))
        }
    }
}
