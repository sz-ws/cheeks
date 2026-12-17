// The shelf's one line of chrome. It names whatever is pointed at, so nothing in the shelf needs a tooltip,
// and it becomes the search field the moment something is typed.
import CheeksMark
import CheeksModel
import SwiftUI

struct ShelfLine: View {
    let session: ShelfSession
    let tuckedCount: Int
    let selectedName: String?

    var body: some View {
        ZStack(alignment: .leading) {
            browsing
                // Gone at once: typed text appears in the same place and must not overlap it.
                .animation(nil) { $0.opacity(session.isSearching ? 0 : 1) }
                .allowsHitTesting(!session.isSearching)
                .accessibilityHidden(session.isSearching)
            searching
        }
        .padding(.leading, ShelfMetrics.inset + ShelfMetrics.artworkEdge)
        .padding(.trailing, ShelfMetrics.inset + ShelfMetrics.artworkEdge - 5)
        .frame(height: ShelfMetrics.lineHeight)
    }

    // MARK: - Browsing

    private var browsing: some View {
        HStack(spacing: 0) {
            Text(label)
                .font(.system(size: 13, weight: isNaming ? .medium : .regular))
                .foregroundStyle(isNaming ? .primary : .secondary)
                .monospacedDigit()
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 8)
            LineButton(session: session, target: .settings, label: tr("設定", "Settings")) {
                session.openSettings()
            } icon: {
                Image(systemName: "gearshape").font(.system(size: 14, weight: .medium))
            }
            .opacity(session.isPointerInside || session.target == .settings ? 1 : 0)
            .animation(ShelfMotion.hover, value: session.isPointerInside)
            LineButton(session: session, target: .tidy, label: tidyLabel, isOn: isTidy) {
                session.model.onToggleTidy()
            } icon: {
                CheeksFace(fullness: isTidy ? 1 : 0).frame(width: 20, height: 20)
            }
            .accessibilityAddTraits(.isToggle)
        }
    }

    private var isTidy: Bool { session.model.preferences.isTidy }
    private var tidyLabel: String {
        isTidy ? tr("整理選單列：開", "Tidy menu bar: on") : tr("整理選單列：關", "Tidy menu bar: off")
    }

    /// The search names its own result, so this side fades out with the words it had.
    private var namedTarget: ShelfTarget? { session.isSearching ? nil : session.target }
    private var isNaming: Bool { session.model.notice != nil || namedTarget != nil }

    private var label: String {
        if let notice = session.model.notice { return notice }
        switch namedTarget {
        case .tidy: return tidyLabel
        case .settings: return tr("設定", "Settings")
        case .item: return selectedName ?? ""
        case nil where session.model.isArranging: return tr("正在調整選單列，先別動滑鼠", "Rearranging. Keep the mouse still")
        case nil where session.content != .icons: return ""
        case nil: return tuckedCount == 0 ? tr("沒有收起的圖示", "Nothing tucked") : tr("收起 \(tuckedCount) 個", "\(tuckedCount) tucked")
        }
    }

    // MARK: - Searching

    private var searching: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .animation(ShelfMotion.hover) { $0.opacity(session.isSearching ? 1 : 0) }
            ShelfSearchField(session: session)
            found
        }
        .allowsHitTesting(session.isSearching)
    }

    /// Always present, and grouped, so it travels with the line when the region resizes. The text field must stay
    /// outside the group: grouping moves it to another view, which ends an input method's composition.
    private var found: some View {
        HStack(spacing: 6) {
            Text(session.isSearching ? selectedName ?? "" : "")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            Button { session.search("", isComposing: false) } label: {
                Image(systemName: "xmark.circle.fill").font(.system(size: 13)).foregroundStyle(.secondary)
                    .frame(width: 28, height: 28).contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(tr("清除搜尋", "Clear search"))
        }
        // Fades only: the position belongs to the region's own spring, or the line would outrun the bottom edge.
        .animation(ShelfMotion.hover) { $0.opacity(session.isSearching ? 1 : 0) }
        .accessibilityHidden(!session.isSearching)
        .geometryGroup()
        .layoutPriority(1)
    }
}

private struct LineButton<Icon: View>: View {
    let session: ShelfSession
    let target: ShelfTarget
    let label: String
    var isOn = false
    let action: () -> Void
    @ViewBuilder let icon: Icon

    var body: some View {
        let isSelected = session.target == target
        Button(action: action) {
            icon
                .foregroundStyle(isSelected || isOn ? .primary : .secondary)
                .frame(width: ShelfMetrics.lineHeight + 2, height: ShelfMetrics.lineHeight)
                .background(.primary.opacity(isSelected ? 0.1 : 0), in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .onHover { session.hover($0 ? target : nil) }
        .animation(ShelfMotion.hover, value: isSelected)
        .accessibilityLabel(label)
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(ShelfMotion.hover, value: configuration.isPressed)
    }
}
