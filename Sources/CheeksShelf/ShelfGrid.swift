// Places tiles exactly where ShelfLayout says. A custom Layout gives every tile a real frame,
// so scrolling to one, context menus and VoiceOver all find it where it is drawn.
import CheeksModel
import SwiftUI

struct ShelfGrid: View {
    static let space = "shelf-grid"

    let session: ShelfSession
    let layout: ShelfLayout
    let items: [BarItem]
    let reveal: CGFloat
    /// The face, in grid coordinates.
    let anchor: CGPoint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let arrivals = arrivalOrder
        ScrollViewReader { scroller in
            ScrollView(.vertical) {
                ShelfFrames(layout: layout, lifted: session.drag.map { ($0.id, $0.center) }) {
                    strip
                    if session.model.arrangement.tucked.isEmpty, session.drag?.isOverBar != false, !session.isSearching { emptyHint }
                    highlight
                    ForEach(items) { item in
                        tile(item, arrival: arrivals[item.id] ?? 0)
                    }
                }
                .contentShape(Rectangle())
                .coordinateSpace(.named(Self.space))
                .onContinuousHover(coordinateSpace: .named(Self.space)) { phase in
                    if case .active(let point) = phase { session.pointerMoved(to: point) } else { session.hover(nil) }
                }
                .animation(ShelfMotion.move, value: layout.ids)
            }
            .scrollDisabled(!layout.scrolls)
            .scrollIndicators(layout.scrolls ? .automatic : .never)
            .onChange(of: session.target) { _, target in
                guard layout.scrolls, !session.isPointerDriven, case .item(let id) = target else { return }
                withAnimation(ShelfMotion.move) { scroller.scrollTo(id) }
            }
        }
        .frame(height: layout.viewportHeight)
    }

    /// Stands for the menu bar. It answers when something is about to be dropped into it.
    @ViewBuilder private var strip: some View {
        if layout.strip != nil {
            let isTarget = session.drag?.isOverBar == true
            RoundedRectangle(cornerRadius: ShelfMetrics.stripRadius, style: .continuous)
                .fill(.primary.opacity(isTarget ? 0.11 : 0.06))
                .opacity(reveal)
                .animation(ShelfMotion.hover, value: isTarget)
                .layoutValue(key: ShelfFrameID.self, value: ShelfFrames.stripID)
                .transition(.opacity)
                .accessibilityHidden(true)
        }
    }

    private var emptyHint: some View {
        Text(tr("拖到這裡收起", "Drag icons here to tuck them away"))
            .font(.system(size: 13))
            .foregroundStyle(.secondary)
            .opacity(reveal)
            .layoutValue(key: ShelfFrameID.self, value: ShelfFrames.hintID)
            .transition(.opacity)
    }

    private func tile(_ item: BarItem, arrival: Int) -> some View {
        let frame = layout.frames[item.id] ?? .zero
        let isLifted = session.drag?.id == item.id
        return ShelfTile(
            item: item, session: session, isSmall: layout.smallIDs.contains(item.id),
            isSelected: session.target == .item(item.id), isLifted: isLifted
        )
        .modifier(Arrival(
            reveal: reveal, index: arrival, count: items.count,
            direction: CGVector(dx: anchor.x - frame.midX, dy: anchor.y - frame.midY), reduceMotion: reduceMotion
        ))
        .layoutValue(key: ShelfFrameID.self, value: item.id)
        .zIndex(isLifted ? 1 : 0)
        .transition(.opacity.combined(with: .scale(scale: reduceMotion ? 1 : 0.9)))
        .id(item.id)
    }

    /// The single selection, for pointer and keyboard alike. It slides because it is one view, not one per tile.
    @ViewBuilder private var highlight: some View {
        if case .item(let id) = session.target, layout.frames[id] != nil {
            let isSmall = layout.smallIDs.contains(id)
            RoundedRectangle(cornerRadius: isSmall ? ShelfMetrics.smallTileRadius : ShelfMetrics.tileRadius, style: .continuous)
                .fill(.primary.opacity(session.chosenID == id ? 0.16 : 0.1))
                .opacity(reveal)
                .layoutValue(key: ShelfFrameID.self, value: id)
                .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: id)
                .transition(.opacity.animation(ShelfMotion.hover))
                .accessibilityHidden(true)
        }
    }

    /// Nearest to the face comes out first.
    private var arrivalOrder: [String: Int] {
        let sorted = layout.ids.sorted { distance($0) < distance($1) }
        return Dictionary(uniqueKeysWithValues: sorted.enumerated().map { ($1, $0) })
    }

    private func distance(_ id: String) -> CGFloat {
        guard let frame = layout.frames[id] else { return 0 }
        return hypot(frame.midX - anchor.x, frame.midY - anchor.y)
    }
}

private struct ShelfFrameID: LayoutValueKey {
    static let defaultValue = ""
}

private struct ShelfFrames: Layout {
    static let stripID = "shelf.strip", hintID = "shelf.hint"

    let layout: ShelfLayout
    /// The dragged icon follows the pointer instead of its slot.
    let lifted: (id: String, center: CGPoint)?

    private func frame(for id: String) -> CGRect? {
        switch id {
        case Self.stripID: layout.strip
        case Self.hintID: layout.strip.map {
            CGRect(x: $0.minX, y: $0.maxY + ShelfMetrics.groupGap, width: $0.width, height: ShelfMetrics.tile)
        }
        default: layout.frames[id]
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { layout.gridSize }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            let id = subview[ShelfFrameID.self]
            guard let frame = frame(for: id) else { continue }
            var center = CGPoint(x: frame.midX, y: frame.midY)
            if let lifted, lifted.id == id { center = lifted.center }
            subview.place(at: CGPoint(x: bounds.minX + center.x, y: bounds.minY + center.y), anchor: .center, proposal: ProposedViewSize(frame.size))
        }
    }
}
