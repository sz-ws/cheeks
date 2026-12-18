// The update window. The hamster is the progress bar: its cheeks hold as much of the update as has arrived.
import CheeksMark
import CheeksModel
import SwiftUI

struct UpdateView: View {
    let model: UpdateModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let notesHeight: CGFloat = 132

    var body: some View {
        VStack(alignment: .leading, spacing: Space.apart) {
            header
            if let notes = model.offer?.notes { NotesView(text: notes, maxHeight: Self.notesHeight).transition(.opacity) }
            footer
        }
        .padding(.horizontal, Space.margin)
        .padding(.top, Space.top)
        .padding(.bottom, 28)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .animation(.settle(unless: reduceMotion), value: model.offer)
    }

    // MARK: - The hamster and what it is doing

    private var header: some View {
        HStack(spacing: Space.related) {
            CheeksFace(fullness: model.phase.fullness)
                .face(width: 96)
                .animation(.settle(unless: reduceMotion), value: model.phase.fullness)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.system(size: 30, weight: .bold, design: .rounded))
                Text(status)
                    .font(.system(size: 15))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var title: String {
        switch model.phase {
        case .checking: "Cheeks"
        case .found, .downloading, .preparing, .installing: ["Cheeks", model.offer?.version].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
        case .upToDate: "Cheeks \(model.currentVersion)"
        case .failed: tr("無法更新", "Couldn’t update")
        }
    }

    private var status: String {
        switch model.phase {
        case .checking: tr("檢查更新中", "Checking for updates")
        case .found(let offer) where offer.isDownloaded: tr("已下載，重新啟動後更新", "Downloaded. Restart to update")
        case .found: tr("有新版本，目前為 \(model.currentVersion)", "New version. You have \(model.currentVersion)")
        case .downloading: tr("下載中 \(model.phase.downloadedText ?? "")", "Downloading \(model.phase.downloadedText ?? "")")
        case .preparing: tr("準備安裝", "Getting ready")
        case .installing: tr("安裝中，Cheeks 將重新開啟", "Installing. Cheeks will reopen")
        case .upToDate: tr("已是最新版本", "Up to date")
        case .failed(let reason): reason
        }
    }

    // MARK: - Answers

    /// Always as tall as a button, so the window keeps its size while the last steps run without one.
    private var footer: some View {
        HStack(spacing: 10) {
            switch model.phase {
            case .checking, .downloading:
                Spacer()
                plain(tr("取消", "Cancel"), .cancel)
            case .found(let offer):
                if !offer.isDownloaded {
                    Button(tr("略過此版本", "Skip This Version")) { model.answer(.skip) }.buttonStyle(.link)
                }
                Spacer()
                plain(tr("稍後", "Later"), .later)
                prominent(offer.isDownloaded ? tr("重新啟動並更新", "Restart to Update") : tr("更新", "Update"), .install)
            case .preparing, .installing:
                Spacer()
            case .upToDate, .failed:
                Spacer()
                prominent(tr("好", "OK"), .acknowledge)
            }
        }
        .frame(height: 30)
    }

    private func plain(_ title: String, _ answer: UpdateAnswer) -> some View {
        Button { model.answer(answer) } label: { Text(title).frame(minWidth: 56) }
            .controlSize(.large)
    }

    private func prominent(_ title: String, _ answer: UpdateAnswer) -> some View {
        Button { model.answer(answer) } label: { Text(title).frame(minWidth: 72) }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
    }
}

/// What changed, as the release wrote it. Grows with the text up to a limit, then scrolls.
private struct NotesView: View {
    let text: String
    let maxHeight: CGFloat
    @State private var height: CGFloat = 0

    var body: some View {
        ScrollView {
            Text(formatted)
                .font(.system(size: 14))
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: min(max(height, 1), maxHeight))
    }

    /// Emphasis and links from Markdown; line breaks and list dashes as written.
    private var formatted: AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}
