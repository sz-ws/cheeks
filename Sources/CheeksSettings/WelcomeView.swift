// First run, three beats in one window. The scene and the button stay and change; only the words are replaced.
import CheeksModel
import SwiftUI

struct WelcomeView: View {
    let model: WelcomeModel
    let hotKey: HotKey?
    let finish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let size = CGSize(width: 480, height: 376)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WelcomeScene(model: model, width: Self.size.width - Space.margin * 2)
            words
                .padding(.top, 24)
            Spacer(minLength: 0)
            footer
        }
        .padding(.horizontal, Space.margin)
        .padding(.top, Space.top)
        .padding(.bottom, 28)
        .frame(width: Self.size.width, height: Self.size.height)
        .task { await model.eat(reduceMotion: reduceMotion) }
        .task(id: model.beat) {
            switch model.beat {
            case .whatItDoes: break
            case .permission: await model.waitForPermission(reduceMotion: reduceMotion)
            case .ready: await model.openOnce(reduceMotion: reduceMotion)
            }
        }
    }

    private var words: some View {
        ZStack(alignment: .topLeading) {
            switch model.beat {
            case .whatItDoes:
                Words(
                    title: tr("放不下的圖示，收進頰囊", "Overflow goes in the cheeks"),
                    lead: tr("按一下倉鼠，選單列往下展開，所有圖示都看得到。\n按任一圖示，開啟原本的選單。", "Click the hamster and the menu bar opens downward, with every icon in view. Click an icon to open its usual menu."))
            case .permission:
                Words(title: tr("先開啟一項權限", "First, one permission"), lead: permissionLead, detail: permissionDetail)
            case .ready:
                Words(title: tr("在選單列按一下倉鼠", "Click the hamster in the menu bar"), lead: readyLead)
            }
        }
        .animation(.fade, value: model.permission.hasAsked)
    }

    private var permissionLead: String {
        guard model.permission.hasAsked else {
            return tr("用來讀取選單列上有哪些圖示，並替你按下圖示。", "To see your menu bar icons and press them for you.")
        }
        return tr(
            "在系統設定的「\(PermissionWatch.paneName)」開啟 Cheeks。\n若詢問範圍，選整部 Mac，因為圖示分屬不同 App。",
            "Turn on Cheeks under \(PermissionWatch.paneName). If asked how much it may control, choose the entire Mac: the icons belong to many apps.")
    }

    private var permissionDetail: String {
        tr("macOS 會警告 Cheeks 能完全控制這部 Mac。權限範圍確實這麼大，Cheeks 只用來讀取選單列、按下圖示。不連網路，不錄製螢幕。",
           "macOS will warn that Cheeks can fully control your Mac. The permission really is that broad. Cheeks only reads the menu bar and presses icons. It never goes online and never records the screen.")
    }

    private var readyLead: String {
        guard let hotKey else { return tr("圖示從選單列往下展開。", "The icons open below the menu bar.") }
        return tr("或在任何 App 中按 \(hotKey.glyphs)。", "Or press \(hotKey.glyphs) in any app.")
    }

    private var footer: some View {
        HStack {
            if model.beat == .permission, model.permission.hasAsked {
                Text(tr("開啟後自動繼續", "Continues by itself once it’s on"))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .transition(.opacity)
            }
            Spacer()
            Button(action: advance) { Text(buttonTitle).frame(minWidth: 72) }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
        }
        .animation(.fade, value: model.permission.hasAsked)
    }

    private var buttonTitle: String {
        switch model.beat {
        case .whatItDoes: tr("繼續", "Continue")
        case .permission: model.permission.buttonTitle
        case .ready: tr("完成", "Done")
        }
    }

    private func advance() {
        switch model.beat {
        case .whatItDoes: model.leaveIntroduction(reduceMotion: reduceMotion)
        case .permission: model.permission.ask()
        case .ready: finish()
        }
    }
}

private struct Words: View {
    let title: String
    let lead: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.system(size: 24, weight: .bold))
                .accessibilityAddTraits(.isHeader)
            Text(lead)
                .font(.system(size: 14))
                .padding(.top, 8)
                .contentTransition(.opacity)
            if let detail {
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .padding(.top, Space.related)
            }
        }
        .lineSpacing(3)
        .fixedSize(horizontal: false, vertical: true)
        .transition(.opacity)
    }
}
