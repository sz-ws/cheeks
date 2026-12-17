// One icon. It draws at full size and scales down in the quiet row, so it stays one object when a search enlarges it.
import CheeksModel
import SwiftUI

struct ShelfTile: View {
    let item: BarItem
    let session: ShelfSession
    let isSmall: Bool
    let isSelected: Bool
    let isLifted: Bool

    @GestureState private var isPressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        artwork
            .frame(width: ShelfMetrics.icon, height: ShelfMetrics.icon)
            .scaleEffect(scale)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .animation(ShelfMotion.hover, value: isPressed || session.chosenID == item.id)
            .animation(ShelfMotion.hover, value: isSelected)
            .gesture(pressOrDrag)
            .onChange(of: isPressed) { if !isPressed { session.gestureEnded() } }
            .contextMenu { ShelfTileMenu(item: item, session: session) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(item.name)
            .accessibilityHint(tr("開啟這個圖示的選單", "Opens this icon’s menu"))
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { session.choose(item.id) }
            .accessibilityActions {
                if !session.isInBar(item.id) {
                    Button(tr("放到選單列", "Show in Menu Bar")) { session.showInBar(item.id) }
                } else if item.ownerID != nil {
                    Button(tr("收進倉鼠", "Tuck Away")) { session.tuckAway(item.id) }
                }
            }
    }

    private var scale: CGFloat {
        let base = isSmall ? ShelfMetrics.smallIcon / ShelfMetrics.icon : 1
        if isLifted { return base * 1.08 }
        return isPressed || session.chosenID == item.id ? base * 0.92 : base
    }

    @ViewBuilder private var artwork: some View {
        switch item.kind {
        case .system(let symbol):
            // Bare glyphs look lighter than app icons, so they are drawn a step heavier than the menu bar does.
            Image(systemName: symbol).font(.system(size: 23, weight: .medium)).foregroundStyle(.primary.opacity(0.85))
        case .app:
            if let url = item.bundleURL {
                Image(nsImage: AppIcons.shared.image(for: url)).resizable().interpolation(.high)
            } else {
                Image(systemName: "app.dashed").font(.system(size: 25)).foregroundStyle(.secondary)
            }
        }
    }

    private var pressOrDrag: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(ShelfGrid.space))
            .updating($isPressed) { _, pressed, _ in pressed = true }
            .onChanged { session.dragMoved(item.id, from: $0.startLocation, to: $0.location) }
            .onEnded { value in
                guard !NSEvent.modifierFlags.contains(.control) else { return }
                session.release(item.id, at: value.location)
            }
    }
}

private struct ShelfTileMenu: View {
    let item: BarItem
    let session: ShelfSession

    var body: some View {
        if !session.isInBar(item.id) {
            let isPinned = session.model.preferences.pinnedIDs.contains(item.id)
            Button(tr("放到選單列", "Show in Menu Bar")) { session.showInBar(item.id) }
            Divider()
            Button(isPinned ? tr("取消置頂", "Unpin") : tr("置頂", "Pin to Top")) { session.togglePin(item.id) }
            Button(tr("從展開區隱藏", "Hide from This Panel")) { session.exclude(item) }
        } else if item.ownerID != nil {
            Button(tr("收進倉鼠", "Tuck Away")) { session.tuckAway(item.id) }
        }
        if case .app = item.kind, let url = item.bundleURL {
            Divider()
            Button(tr("開啟 App", "Open App")) {
                session.onClose()
                NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, error in
                    if let error { NSLog("[Shelf] could not open an app: \((error as NSError).code)") }
                }
            }
            Button(tr("在 Finder 中顯示", "Show in Finder")) {
                session.onClose()
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        }
    }
}
