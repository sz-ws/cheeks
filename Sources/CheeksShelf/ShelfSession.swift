// Everything that is true only while the shelf is open: the search, the one selection, the drag.
import AppKit
import CheeksModel
import Observation
import SwiftUI

enum ShelfTarget: Equatable {
    case item(String), tidy, settings
}

@MainActor @Observable
final class ShelfSession {
    struct Drag: Equatable {
        let id: String
        /// From the icon's centre to where it was grabbed.
        let grab: CGSize
        var location: CGPoint
        /// Both groups as they would be if the icon were dropped now.
        var bar: [String]
        var tucked: [String]
        var isOverBar: Bool { bar.contains(id) }
        var center: CGPoint { CGPoint(x: location.x - grab.width, y: location.y - grab.height) }
    }

    /// What the region holds when it isn't a grid of icons.
    enum Content: Equatable { case icons, permission, loading, nothing, allHidden }

    let model: ShelfModel
    var isRevealed = false
    var anchorX: CGFloat = 0
    var screenSize = CGSize(width: 1512, height: 982)

    private(set) var query = ""
    private(set) var isComposing = false
    private(set) var target: ShelfTarget?
    private(set) var drag: Drag?
    private(set) var chosenID: String?
    var isPointerInside = false

    @ObservationIgnored var onChoose: (BarItem) -> Void = { _ in }
    @ObservationIgnored var onClose: () -> Void = {}
    @ObservationIgnored private(set) var isPointerDriven = false
    @ObservationIgnored private var lastPointer = CGPoint.zero
    @ObservationIgnored private var isDragCancelled = false

    init(model: ShelfModel) { self.model = model }

    // MARK: - Derived

    var isSearching: Bool { !query.isEmpty || isComposing }

    var content: Content {
        if model.phase == .needsPermission { return .permission }
        if !model.arrangement.isEmpty { return .icons }
        if model.phase == .loading { return .loading }
        return model.snapshot.items.isEmpty ? .nothing : .allHidden
    }

    var items: [BarItem] { ShelfSearch.results(for: query, in: model.arrangement.all) }

    var layout: ShelfLayout {
        let arrangement = model.arrangement
        let maxHeight = screenSize.height * ShelfMetrics.maxHeightShare
        let browsing = ShelfLayout.browsing(
            tucked: drag?.tucked ?? arrangement.tucked.map(\.id), visible: drag?.bar ?? arrangement.visible.map(\.id),
            maxHeight: maxHeight
        )
        return query.isEmpty ? browsing : .searching(results: items.map(\.id), within: browsing, maxHeight: maxHeight)
    }

    // MARK: - Search

    /// While an input method composes, the last committed search stays in force. The region keeps its size,
    /// so the candidate window, which hangs from the text, doesn't move until the word is chosen.
    func search(_ text: String, isComposing: Bool) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        withAnimation(ShelfMotion.move) {
            self.isComposing = isComposing
            guard !isComposing, cleaned != query else { return }
            drag = nil
            query = cleaned
            isPointerDriven = false
            target = cleaned.isEmpty ? nil : items.first.map { .item($0.id) }
        }
    }

    // MARK: - Selection

    /// Called at opening, so a pointer already resting where the shelf appears selects nothing.
    func begin() {
        lastPointer = NSEvent.mouseLocation
        chosenID = nil
    }

    func reset() {
        query = ""
        isComposing = false
        target = nil
        drag = nil
        chosenID = nil
        isPointerInside = false
    }

    /// Ignores hover events caused by tiles moving or scrolling under a pointer that isn't moving itself.
    func pointerMoved(to point: CGPoint, mouse: CGPoint = NSEvent.mouseLocation) {
        guard drag == nil, chosenID == nil, hypot(mouse.x - lastPointer.x, mouse.y - lastPointer.y) >= 2 else { return }
        lastPointer = mouse
        guard let id = layout.id(at: point) else { return }
        hover(.item(id))
    }

    func hover(_ control: ShelfTarget?) {
        guard drag == nil else { return }
        if let control {
            isPointerDriven = true
            if target != control { target = control }
        } else if isPointerDriven {
            target = isSearching ? items.first.map { .item($0.id) } : nil
        }
    }

    func move(_ direction: ShelfDirection) {
        var current: String?
        if case .item(let id) = target { current = id }
        guard let next = ShelfNavigation.next(from: current, direction, in: layout) else { return }
        select(.item(next))
    }

    /// Tab visits the icons as one stop, then the two controls.
    func tab(backward: Bool) {
        let first = layout.byImportance.first.map(ShelfTarget.item)
        let stops = [first, isSearching ? nil : .settings, isSearching ? nil : .tidy].compactMap(\.self)
        guard !stops.isEmpty else { return }
        let current: Int? = switch target {
        case .item: first == nil ? nil : 0
        case let control?: stops.firstIndex(of: control)
        case nil: nil
        }
        let next = current.map { ($0 + (backward ? stops.count - 1 : 1)) % stops.count } ?? (backward ? stops.count - 1 : 0)
        select(stops[next])
    }

    private func select(_ target: ShelfTarget) {
        isPointerDriven = false
        lastPointer = NSEvent.mouseLocation
        self.target = target
    }

    // MARK: - Actions

    func activateTarget() {
        switch target {
        case .item(let id): choose(id)
        case .tidy: model.onToggleTidy()
        case .settings: openSettings()
        case nil: break
        }
    }

    func choose(_ id: String) {
        guard chosenID == nil, let item = model.arrangement.all.first(where: { $0.id == id }) else { return }
        chosenID = id
        target = .item(id)
        onChoose(item)
    }

    func choose(position: Int) {
        let ids = layout.byImportance
        guard ids.indices.contains(position) else { return }
        choose(ids[position])
    }

    func openSettings() {
        onClose()
        model.onOpenSettings()
    }

    /// Steps back once: the drag, then the search, then the shelf.
    func escape() {
        if drag != nil {
            isDragCancelled = true
            withAnimation(ShelfMotion.move) { drag = nil }
        } else if isSearching {
            search("", isComposing: false)
        } else {
            onClose()
        }
    }

    func togglePin(_ id: String) {
        let pinned = model.preferences.pinnedIDs
        withAnimation(ShelfMotion.move) {
            model.preferences.pinnedIDs = pinned.contains(id) ? pinned.filter { $0 != id } : pinned + [id]
        }
    }

    func exclude(_ item: BarItem) {
        withAnimation(ShelfMotion.move) {
            target = nil
            model.preferences.excludedIDs += [item.id]
        }
        model.showNotice(tr("已隱藏「\(item.name)」，可在設定中恢復", "\(item.name) hidden here. Restore it in Settings"))
    }

    // MARK: - The menu bar

    func isInBar(_ id: String) -> Bool { model.arrangement.visible.contains { $0.id == id } }

    func showInBar(_ id: String) {
        commitBar([id] + model.arrangement.visible.map(\.id).filter { $0 != id }, moved: id)
    }

    func tuckAway(_ id: String) {
        commitBar(model.arrangement.visible.map(\.id).filter { $0 != id }, moved: id)
    }

    /// macOS draws these itself and leaves no way to put them away from here.
    func isFromSystem(_ id: String) -> Bool { model.snapshot.items.contains { $0.id == id && $0.ownerID == nil } }

    private func commitBar(_ ids: [String], moved id: String) {
        withAnimation(ShelfMotion.move) {
            target = nil
            guard model.arrangeBar(withSiblings(of: id, in: ids), moved: id) else { return }
            // An icon put away from here must stay reachable from here.
            if model.preferences.excludedIDs.contains(id) {
                model.preferences.excludedIDs = model.preferences.excludedIDs.filter { $0 != id }
            }
        }
    }

    /// All icons of one app share a switch, so they come and go together.
    private func withSiblings(of id: String, in ids: [String]) -> [String] {
        let items = model.snapshot.items
        guard let owner = items.first(where: { $0.id == id })?.ownerID else { return ids }
        let siblings = items.filter { $0.ownerID == owner && $0.id != id }.map(\.id)
        guard let index = ids.firstIndex(of: id) else { return ids.filter { !siblings.contains($0) } }
        return ids[...index] + siblings.filter { !ids.contains($0) } + ids[(index + 1)...]
    }

    // MARK: - Dragging

    func dragMoved(_ id: String, from start: CGPoint, to location: CGPoint) {
        guard !isDragCancelled, chosenID == nil else { return }
        if drag == nil {
            // A shaky click stays a click.
            guard hypot(location.x - start.x, location.y - start.y) > 6, !isSearching, let frame = layout.frames[id] else { return }
            let arrangement = model.arrangement
            if let item = arrangement.visible.first(where: { $0.id == id }), item.isFixedInPlace {
                isDragCancelled = true
                model.showNotice(tr("「\(item.name)」的位置由 macOS 固定", "macOS keeps \(item.name) in place"))
                return
            }
            target = nil
            drag = Drag(
                id: id, grab: CGSize(width: start.x - frame.midX, height: start.y - frame.midY), location: location,
                bar: arrangement.visible.map(\.id), tucked: arrangement.tucked.map(\.id)
            )
        }
        guard var moved = drag else { return }
        moved.location = location
        drag = moved
        let layout = layout
        let isStuckInBar = moved.isOverBar && isFromSystem(id)
        let isOverBar = isStuckInBar || layout.isOverBar(location, wasOverBar: moved.isOverBar)
        let group = isOverBar ? moved.bar : moved.tucked
        let next: [String]
        if let current = group.firstIndex(of: id) {
            let slot = ShelfNavigation.slot(for: moved.center, slots: group.compactMap { layout.frames[$0] }, current: current)
            next = place(id, at: slot, in: group, isBar: isOverBar)
        } else {
            let slot = ShelfNavigation.entry(for: moved.center, slots: group.compactMap { layout.frames[$0] })
            next = place(id, at: slot, in: group + [id], isBar: isOverBar)
        }
        guard next != group else { return }
        moved.bar = isOverBar ? next : moved.bar.filter { $0 != id }
        moved.tucked = isOverBar ? moved.tucked.filter { $0 != id } : next
        withAnimation(ShelfMotion.move) { drag = moved }
    }

    private func place(_ id: String, at slot: Int, in ids: [String], isBar: Bool) -> [String] {
        guard isBar else { return ShelfReorder.move(id, to: slot, in: ids, pinned: Set(model.preferences.pinnedIDs)) }
        let others = ids.filter { $0 != id }
        let fixed = Set(model.snapshot.items.filter(\.isFixedInPlace).map(\.id))
        let limit = others.firstIndex(where: fixed.contains) ?? others.count
        var placed = others
        placed.insert(id, at: min(slot, limit))
        return placed
    }

    func release(_ id: String, at location: CGPoint) {
        if let drag {
            if drag.isOverBar, isFromSystem(id), !layout.isOverBar(location, wasOverBar: true),
               let name = model.snapshot.items.first(where: { $0.id == id })?.name {
                model.showNotice(tr("「\(name)」屬於 macOS，可在「系統設定 › 選單列」關閉", "\(name) belongs to macOS. Turn it off in System Settings › Menu Bar"))
            }
            withAnimation(ShelfMotion.move) {
                if !drag.isOverBar { model.preferences.order = ShelfReorder.merge(drag.tucked, into: model.preferences.order) }
                commitBar(drag.bar, moved: id)
                self.drag = nil
            }
        } else if !isDragCancelled, layout.frames[id]?.contains(location) == true {
            choose(id)
        }
    }

    /// The gesture is over, whether it finished or the system took it away.
    func gestureEnded() {
        isDragCancelled = false
        guard drag != nil else { return }
        withAnimation(ShelfMotion.move) { drag = nil }
    }
}
