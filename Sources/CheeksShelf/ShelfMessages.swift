// What the region says when it has no icons to show.
import CheeksMark
import CheeksModel
import SwiftUI

struct ShelfMessage: View {
    let content: ShelfSession.Content

    var body: some View {
        Group {
            switch content {
            case .loading: LateSpinner()
            case .allHidden: text(tr("所有圖示都設為不顯示，可在設定中恢復", "Every icon is hidden. Restore them in Settings"))
            default: text(tr("選單列目前沒有其他圖示", "No other icons in the menu bar"))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: ShelfMetrics.messageHeight)
        .padding(.horizontal, ShelfMetrics.inset * 2)
    }

    private func text(_ string: String) -> some View {
        Text(string).font(.system(size: 13)).foregroundStyle(.secondary).multilineTextAlignment(.center)
    }
}

struct NoResults: View {
    let query: String

    var body: some View {
        VStack(spacing: 4) {
            Text(tr("找不到「\(query)」", "No icon matches “\(query)”"))
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(1)
                .truncationMode(.middle)
            Text(tr("按 Esc 回到全部圖示", "Press Esc to see every icon"))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, ShelfMetrics.inset * 2)
        .accessibilityElement(children: .combine)
    }
}

struct PermissionMessage: View {
    let grant: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            CheeksFace(fullness: 0).frame(width: 48, height: 48)
            Text(tr("允許「覆蓋系統與App防護」，\nCheeks 才能讀取選單列圖示", "Allow “System & App Protection Override” to show your icons"))
                .font(.system(size: 14, weight: .medium))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
            Button(tr("允許…", "Allow…"), action: grant)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .padding(.top, 20)
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Reading the bar usually takes less than 200 ms. A spinner that appears and vanishes is worse than none.
private struct LateSpinner: View {
    @State private var isLate = false

    var body: some View {
        ProgressView().controlSize(.small)
            .opacity(isLate ? 1 : 0)
            .accessibilityLabel(tr("讀取選單列", "Reading the menu bar"))
            .task {
                try? await Task.sleep(for: .milliseconds(200))
                withAnimation(ShelfMotion.hover) { isLate = true }
            }
    }
}
