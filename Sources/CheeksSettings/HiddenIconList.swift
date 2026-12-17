// Icons the user took out of the shelf, each with the way back.
import CheeksModel
import SwiftUI

struct HiddenIconList: View {
    let ids: [String]
    let name: (String) -> String
    let bringBack: (String) -> Void

    private static let rowHeight: CGFloat = 28
    private static let visibleRows = 6

    var body: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            Text(tr("不在展開區的圖示", "Hidden from the shelf"))
                .font(.system(size: 14, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(ids, id: \.self) { id in
                        row(name(id), id: id).transition(.opacity)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: CGFloat(min(ids.count, Self.visibleRows)) * Self.rowHeight)
        }
    }

    private func row(_ name: String, id: String) -> some View {
        HStack(spacing: Space.related) {
            Text(name).lineLimit(1).truncationMode(.middle)
            Spacer(minLength: 0)
            Button(tr("放回", "Bring back")) { bringBack(id) }
                .buttonStyle(.link)
                .accessibilityLabel(tr("放回 \(name)", "Bring back \(name)"))
        }
        .font(.system(size: 13))
        .frame(height: Self.rowHeight)
    }
}
