import AppKit
import CheeksModel
import Testing
@testable import CheeksShelf

@MainActor @Suite struct SessionTests {
    let session: ShelfSession
    let preferences: Preferences

    init() {
        preferences = Preferences(store: MemoryDefaults())
        let model = ShelfModel(preferences: preferences)
        model.phase = .ready
        model.snapshot = BarSnapshot(
            items: ids(14).map { item($0, name: "App \($0)") } + ids(6, "v").map { item($0, tucked: false) },
            ownFrame: nil, overflowFrame: nil, leadingLimit: -1000
        )
        session = ShelfSession(model: model)
        session.begin()
    }

    private func center(_ id: String) -> CGPoint {
        let frame = session.layout.frames[id]!
        return CGPoint(x: frame.midX, y: frame.midY)
    }

    @Test func aRestingPointerLeavesTheKeyboardSelectionAlone() {
        let mouse = NSEvent.mouseLocation
        session.move(.down)
        session.pointerMoved(to: center("t5"), mouse: mouse)
        #expect(session.target == .item("t0"))
        session.pointerMoved(to: center("t5"), mouse: CGPoint(x: mouse.x + 5, y: mouse.y))
        #expect(session.target == .item("t5"))
    }

    @Test func typingSelectsTheFirstResultAndEscapeStepsBack() {
        var closed = false
        session.onClose = { closed = true }
        session.search("app t1", isComposing: false)
        #expect(session.layout.ids == ["t1", "t10", "t11", "t12", "t13"])
        #expect(session.target == .item("t1"))
        session.escape()
        #expect(session.query.isEmpty && !closed)
        session.escape()
        #expect(closed)
    }

    @Test func composingDoesNotFilter() {
        session.search("", isComposing: true)
        #expect(session.isSearching)
        #expect(session.layout.ids.count == 20)
    }

    @Test func composingFreezesTheSizeUntilCommitted() {
        session.search("app t1", isComposing: false)
        let found = session.layout
        session.search("app t1", isComposing: true)
        #expect(session.layout == found)
        // Composing over a selection removes the old text first. That must not grow the region back either.
        session.search("", isComposing: true)
        #expect(session.layout == found)
        session.search("", isComposing: false)
        #expect(session.layout.height > found.height)
    }

    @Test func aShakyClickOpensAndDoesNotReorder() {
        var opened: String?
        session.onChoose = { opened = $0.id }
        let start = center("t3"), end = CGPoint(x: start.x + 4, y: start.y + 2)
        session.dragMoved("t3", from: start, to: end)
        session.release("t3", at: end)
        session.gestureEnded()
        #expect(opened == "t3")
        #expect(preferences.order.isEmpty)
    }

    @Test func draggingReordersAndCancellingDoesNot() {
        let start = center("t0"), end = center("t2")
        session.dragMoved("t0", from: start, to: end)
        session.escape()
        session.dragMoved("t0", from: start, to: end)
        session.release("t0", at: end)
        session.gestureEnded()
        #expect(preferences.order.isEmpty)

        session.dragMoved("t0", from: start, to: end)
        #expect(session.layout.byImportance.prefix(3) == ["t1", "t2", "t0"])
        session.release("t0", at: end)
        session.gestureEnded()
        #expect(session.layout.byImportance.prefix(3) == ["t1", "t2", "t0"])
    }

    @Test func tabVisitsIconsThenControls() {
        session.tab(backward: false)
        #expect(session.target == .item("t0"))
        session.tab(backward: false)
        #expect(session.target == .settings)
        session.tab(backward: false)
        #expect(session.target == .tidy)
        session.tab(backward: false)
        #expect(session.target == .item("t0"))
    }

    @Test func choosingOnlyHappensOnce() {
        var count = 0
        session.onChoose = { _ in count += 1 }
        session.choose(position: 0)
        session.choose(position: 1)
        #expect(count == 1)
    }

    // MARK: - The menu bar

    private func drag(_ id: String, to end: CGPoint) {
        let start = center(id)
        session.dragMoved(id, from: start, to: CGPoint(x: start.x, y: start.y + 8))
        session.dragMoved(id, from: start, to: end)
        session.release(id, at: end)
        session.gestureEnded()
    }

    @Test func draggingUpPutsAnIconInTheBarAndFoldsTheRest() {
        var order: BarOrder?
        session.model.onArrange = { order = $0 }
        drag("t3", to: CGPoint(x: center("v2").x - 4, y: center("v2").y))
        #expect(order == BarOrder(shown: ["v0", "v1", "t3", "v2", "v3", "v4", "v5"], foldsTheRest: true))
        // Shown at once, while the real bar still has to follow.
        #expect(session.model.arrangement.visible.map(\.id) == order?.shown)
        #expect(!session.model.arrangement.tucked.contains { $0.id == "t3" })
    }

    @Test func draggingDownTucksAnIconAndKeepsItReachable() {
        var order: BarOrder?
        session.model.onArrange = { order = $0 }
        preferences.excludedIDs = ["v1"]
        #expect(session.model.arrangement.visible.contains { $0.id == "v1" })
        drag("v1", to: center("t9"))
        #expect(order == BarOrder(shown: ["v0", "v2", "v3", "v4", "v5"], foldsTheRest: true))
        #expect(preferences.excludedIDs.isEmpty)
        #expect(session.model.arrangement.tucked.contains { $0.id == "v1" })
    }

    @Test func reorderingTheBarFoldsNothingByItself() {
        var order: BarOrder?
        session.model.onArrange = { order = $0 }
        drag("v0", to: center("v2"))
        #expect(order == BarOrder(shown: ["v1", "v2", "v0", "v3", "v4", "v5"], foldsTheRest: false))
        session.model.finishArranging()
        #expect(session.model.arrangement.visible.map(\.id) == ids(6, "v"))
    }

    @Test func aFullBarRefuses() {
        var isAsked = false
        session.model.onArrange = { _ in isAsked = true }
        let full = session.model.snapshot
        session.model.snapshot = BarSnapshot(items: full.items, ownFrame: nil, overflowFrame: nil, leadingLimit: 0)
        session.showInBar("t3")
        #expect(!isAsked && session.model.notice != nil)
        #expect(session.model.arrangement.tucked.contains { $0.id == "t3" })
    }

    @Test func theClockCannotBeDraggedOrPassed() {
        let clock = "com.apple.menuextra.clock"
        let model = session.model
        model.snapshot = BarSnapshot(
            items: ids(4).map { item($0) } + [item("v0", tucked: false), item(clock, tucked: false)],
            ownFrame: nil, overflowFrame: nil, leadingLimit: -1000
        )
        var orders: [BarOrder] = []
        model.onArrange = { orders.append($0) }
        drag(clock, to: center("t1"))
        #expect(orders.isEmpty)
        drag("t0", to: CGPoint(x: center(clock).x + 30, y: center(clock).y))
        #expect(orders.last?.shown == ["v0", "t0", clock])
    }

    private func show(_ items: [BarItem]) {
        session.model.snapshot = BarSnapshot(items: items, ownFrame: nil, overflowFrame: nil, leadingLimit: -1000)
    }

    @Test func systemIconsCannotBeTuckedAway() {
        let wifi = "com.apple.menuextra.wifi"
        show(ids(4).map { item($0) } + [item(wifi, tucked: false), item("v0", tucked: false)])
        var orders: [BarOrder] = []
        session.model.onArrange = { orders.append($0) }
        drag(wifi, to: CGPoint(x: center(wifi).x, y: center("t1").y))
        #expect(orders.isEmpty && session.model.notice != nil)
        #expect(session.isInBar(wifi))
    }

    @Test func iconsOfOneAppMoveTogether() {
        show([item("x#1", bundleID: "x"), item("x#2", bundleID: "x"), item("t0"), item("v0", tucked: false)])
        var order: BarOrder?
        session.model.onArrange = { order = $0 }
        session.showInBar("x#1")
        #expect(order?.shown == ["x#1", "x#2", "v0"])
        session.tuckAway("x#2")
        #expect(order?.shown == ["v0"])
    }

    @Test func saysWhenAnIconWouldNotLeave() {
        session.tuckAway("v0")
        preferences.isTidy = true
        session.model.finishArranging()
        #expect(session.model.notice != nil)
    }

    @Test func anIconThatShouldHaveLeftIsNotTakenForAChosenOne() {
        session.model.isSwitchedOff = { $0 == "v0" }
        var order: BarOrder?
        session.model.onArrange = { order = $0 }
        session.tuckAway("v3")
        #expect(order?.shown == ["v1", "v2", "v4", "v5"])
        session.model.finishArranging()
        drag("v0", to: center("v2"))
        #expect(order?.shown.contains("v0") == true)
    }
}
