// The region and what's in it. The view fills a window as wide as the screen that never moves or resizes;
// only the region inside it does, so its width and position can animate with its contents.
import CheeksModel
import SwiftUI

struct ShelfView: View {
    let session: ShelfSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let layout = session.layout
        let size = size(for: layout)
        let leading = ShelfLayout.leading(width: size.width, anchorX: session.anchorX, screenWidth: session.screenSize.width)
        let reveal: CGFloat = session.isRevealed ? 1 : 0

        ZStack(alignment: .bottom) {
            ShelfSurface(reveal: reduceMotion ? 1 : reveal)
            region(layout, reveal: reveal, anchorX: session.anchorX - leading)
                .frame(width: size.width, height: size.height)
                .frame(width: size.width + 2 * ShelfMetrics.shoulder, height: size.height + ShelfShape.overhang, alignment: .bottom)
                .clipShape(ShelfShape(reveal: reduceMotion ? 1 : reveal))
        }
        .frame(width: size.width + 2 * ShelfMetrics.shoulder, height: size.height + ShelfShape.overhang)
        .contentShape(Rectangle())
        .onHover { session.isPointerInside = $0 }
        .opacity(reduceMotion ? reveal : min(1, reveal * 6))
        .offset(x: leading - ShelfMetrics.shoulder, y: -ShelfShape.overhang)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .animation(ShelfMotion.move, value: size)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(tr("選單列圖示", "Menu bar icons"))
    }

    private func size(for layout: ShelfLayout) -> CGSize {
        switch session.content {
        case .icons: CGSize(width: layout.width, height: layout.height)
        case .permission: ShelfMetrics.permissionSize
        default: CGSize(
            width: ShelfMetrics.permissionSize.width,
            height: ShelfMetrics.messageHeight + ShelfMetrics.lineHeight + ShelfMetrics.inset
        )
        }
    }

    @ViewBuilder private func region(_ layout: ShelfLayout, reveal: CGFloat, anchorX: CGFloat) -> some View {
        if session.content == .permission {
            PermissionMessage {
                session.onClose()
                session.model.onGrantPermission()
            }
            .opacity(reveal)
        } else {
            let arrangement = session.model.arrangement
            VStack(spacing: 0) {
                if session.content == .icons {
                    ShelfGrid(session: session, layout: layout, items: session.items, reveal: reveal, anchor: CGPoint(x: anchorX, y: -12))
                        .overlay { if layout.ids.isEmpty { NoResults(query: session.query).transition(.opacity) } }
                        .padding(.bottom, ShelfMetrics.lineGap)
                } else {
                    ShelfMessage(content: session.content)
                }
                ShelfLine(session: session, tuckedCount: arrangement.tucked.count, selectedName: selectedName(in: arrangement))
                    .modifier(Arrival(reveal: reveal, index: 1, count: 2, direction: CGVector(dx: 0, dy: -1), reduceMotion: reduceMotion))
                    .padding(.bottom, ShelfMetrics.inset)
            }
        }
    }

    private func selectedName(in arrangement: ShelfArrangement) -> String? {
        guard case .item(let id) = session.target else { return nil }
        return arrangement.all.first { $0.id == id }?.name
    }
}
