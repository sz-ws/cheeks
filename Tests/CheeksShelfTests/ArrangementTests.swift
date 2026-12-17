import CheeksModel
import Testing
@testable import CheeksShelf

@Suite struct ArrangementTests {
    @Test func pinnedThenUserOrderThenBarOrder() {
        let result = ShelfArrangement(items: ["a", "b", "c", "d"].map { item($0) }, pinned: ["d"], order: ["c"], excluded: [])
        #expect(result.tucked.map(\.id) == ["d", "c", "a", "b"])
    }

    @Test func splitsByPlacementAndDropsExcludedAndDuplicates() {
        let items = [item("a"), item("b", tucked: false), item("x"), item("a")]
        let result = ShelfArrangement(items: items, pinned: [], order: [], excluded: ["x"])
        #expect(result.tucked.map(\.id) == ["a"])
        #expect(result.visible.map(\.id) == ["b"])
    }

    @Test func movingStaysOnItsSideOfThePins() {
        #expect(ShelfReorder.move("c", to: 0, in: ["p", "a", "b", "c"], pinned: ["p"]) == ["p", "c", "a", "b"])
        #expect(ShelfReorder.move("p", to: 3, in: ["p", "q", "a", "b"], pinned: ["p", "q"]) == ["q", "p", "a", "b"])
        #expect(ShelfReorder.move("a", to: 99, in: ["a", "b"], pinned: []) == ["b", "a"])
    }

    @Test func mergingKeepsThePlacesOfAppsThatAreNotRunning() {
        #expect(ShelfReorder.merge(["b", "a"], into: ["a", "gone", "b"]) == ["b", "gone", "a"])
        #expect(ShelfReorder.merge(["b", "a"], into: []) == ["b", "a"])
    }
}

@Suite struct SearchTests {
    let items = [
        item("1", name: "系統監視", bundleID: "com.apple.ActivityMonitor", app: "Activity Monitor"),
        item("2", name: "Clean Desk", bundleID: "org.sample.tidydesk", app: "Clean Desk"),
        item("3", name: "Café", bundleID: "com.example.coffee", app: "Cafe"),
        item("4", name: "X Clean", bundleID: "com.example.other", app: "X Clean"),
    ]
    private func find(_ query: String) -> [String] { ShelfSearch.results(for: query, in: items).map(\.id) }

    @Test func matchesLocalizedNameFileNameAndBundleID() {
        #expect(find("監視") == ["1"])
        #expect(find("activity") == ["1"])
        #expect(find("sample") == ["2"])
        #expect(find("com.example") == ["3", "4"])
    }

    @Test func prefixMatchesComeFirst() { #expect(find("clean") == ["2", "4"]) }
    @Test func ignoresCaseWidthAndAccents() {
        #expect(find("CAFE") == ["3"])
        #expect(find("ｃａｆé") == ["3"])
    }
    @Test func comAloneDoesNotMatchEveryBundleID() { #expect(find("com") == []) }
    @Test func blankQueryReturnsEverything() { #expect(find("  ").count == 4) }
}
