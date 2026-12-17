import CoreGraphics
import Testing
@testable import CheeksShelf

@Suite struct LayoutTests {
    @Test(arguments: [(0, 0), (1, 1), (3, 3), (8, 8), (9, 5), (14, 7), (16, 8), (17, 6), (40, 8)])
    func columnsFillTheirRows(count: Int, expected: Int) { #expect(ShelfLayout.columns(for: count) == expected) }

    @Test func framesNeverOverlapAndStayInside() {
        for (tucked, visible) in [(1, 0), (3, 6), (14, 6), (0, 5), (40, 14)] {
            let layout = ShelfLayout.browsing(tucked: ids(tucked), visible: ids(visible, "v"), maxHeight: 590)
            let frames = layout.ids.compactMap { layout.frames[$0] }
            #expect(frames.count == tucked + visible)
            for (i, a) in frames.enumerated() {
                #expect(CGRect(origin: .zero, size: layout.gridSize).insetBy(dx: ShelfMetrics.inset - 0.01, dy: 0).contains(a))
                for b in frames.dropFirst(i + 1) { #expect(!a.insetBy(dx: 0.01, dy: 0.01).intersects(b)) }
            }
        }
    }

    @Test func theBarRowIsOnTopAgainstTheRightEnd() {
        let layout = ShelfLayout.browsing(tucked: ids(14), visible: ids(6, "v"), maxHeight: 590)
        let strip = layout.strip!
        #expect(layout.frames["v5"]!.maxX == strip.maxX - ShelfMetrics.stripPadding)
        #expect(ids(6, "v").allSatisfy { strip.contains(layout.frames[$0]!) })
        #expect(layout.frames["t0"]!.minY == strip.maxY + ShelfMetrics.groupGap)
    }

    @Test func anEmptyGridKeepsRoomToDropInto() {
        let layout = ShelfLayout.browsing(tucked: [], visible: ids(6, "v"), maxHeight: 590)
        #expect(layout.gridSize.height == layout.strip!.maxY + ShelfMetrics.groupGap + ShelfMetrics.tile)
    }

    @Test func theBorderBetweenTheGroupsDoesNotFlicker() {
        let layout = ShelfLayout.browsing(tucked: ids(14), visible: ids(6, "v"), maxHeight: 590)
        let justBelow = CGPoint(x: 100, y: layout.strip!.maxY + 6)
        #expect(layout.isOverBar(justBelow, wasOverBar: true))
        #expect(!layout.isOverBar(justBelow, wasOverBar: false))
    }

    @Test func fortyIconsScrollWithinTheCapWithACutRow() {
        let layout = ShelfLayout.browsing(tucked: ids(40), visible: ids(6, "v"), maxHeight: 300)
        #expect(layout.scrolls)
        #expect(layout.height <= 300)
        let rows = (layout.viewportHeight - layout.frames["t0"]!.minY) / ShelfMetrics.tile
        #expect(rows.truncatingRemainder(dividingBy: 1) == 0.5)
    }

    @Test(arguments: [(0, 1), (1, 1), (7, 1), (8, 2)])
    func searchingClosesUpToTheResults(count: Int, rows: Int) {
        let browsing = ShelfLayout.browsing(tucked: ids(14), visible: ids(6, "v"), maxHeight: 590)
        let found = ShelfLayout.searching(results: ids(count), within: browsing, maxHeight: 590)
        #expect(found.width == browsing.width)
        #expect(found.viewportHeight == ShelfMetrics.topInset + CGFloat(rows) * ShelfMetrics.tile)
        #expect(count == 0 || found.frames["t0"]!.minX == browsing.frames["t0"]!.minX)
    }

    @Test func regionStaysOnScreen() {
        let width: CGFloat = 388
        #expect(ShelfLayout.leading(width: width, anchorX: 1480, screenWidth: 1512) + width + ShelfMetrics.shoulder <= 1512 - ShelfMetrics.screenMargin)
        #expect(ShelfLayout.leading(width: width, anchorX: 5, screenWidth: 1512) == 18)
        #expect(ShelfLayout.leading(width: width, anchorX: 700, screenWidth: 1512) == 506)
    }

    @Test func arrivalsStartLateAndAllFinish() {
        #expect(ShelfMotion.arrival(0, index: 0, count: 20) == 0)
        #expect(ShelfMotion.arrival(1, index: 19, count: 20) == 1)
        #expect(ShelfMotion.arrival(0.5, index: 0, count: 20) > ShelfMotion.arrival(0.5, index: 19, count: 20))
    }
}

@Suite struct NavigationTests {
    let layout = ShelfLayout.browsing(tucked: ids(14), visible: ids(6, "v"), maxHeight: 590)
    private func go(_ id: String?, _ direction: ShelfDirection) -> String? { ShelfNavigation.next(from: id, direction, in: layout) }

    @Test func startsAtEitherEnd() {
        #expect(go(nil, .down) == "t0")
        #expect(go(nil, .left) == "v5")
    }
    @Test func movesWithinAndAcrossGroups() {
        #expect(go("t2", .down) == "t9")
        #expect(go("t9", .up) == "t2")
        #expect(go("v5", .right) == "t0")
        #expect(go("v5", .down) == "t6")
        #expect(go("t6", .up) == "v5")
    }
    @Test func stopsAtTheEdges() {
        #expect(go("v2", .up) == "v2")
        #expect(go("t9", .down) == "t9")
        #expect(go("v0", .left) == "v0")
        #expect(go("t13", .right) == "t13")
    }
    @Test func slotsDoNotFlickerAtTheMidpoint() {
        let slots = [CGRect(x: 0, y: 0, width: 52, height: 52), CGRect(x: 52, y: 0, width: 52, height: 52)]
        #expect(ShelfNavigation.slot(for: CGPoint(x: 54, y: 26), slots: slots, current: 0) == 0)
        #expect(ShelfNavigation.slot(for: CGPoint(x: 60, y: 26), slots: slots, current: 0) == 1)
        #expect(ShelfNavigation.slot(for: CGPoint(x: 50, y: 26), slots: slots, current: 1) == 1)
    }
}
