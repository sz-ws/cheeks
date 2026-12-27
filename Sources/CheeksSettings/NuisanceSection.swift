// The two indicators of System & App Protection Override, and the apps they may be hidden for.
import AppKit
import CheeksModel
import SwiftUI

struct NuisanceSection: View {
    @Bindable var preferences: Preferences
    let actions: NuisanceActions
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var model: NuisanceModel { actions.model }
    private var isHidingAny: Bool { !preferences.hiddenNuisances.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.related) {
            ForEach(model.available, id: \.self) { nuisance in
                SettingRow(title: title(nuisance), note: note(nuisance)) {
                    Toggle(title(nuisance), isOn: isHidden(nuisance)).settingSwitch().disabled(model.asking != nil)
                }
            }
            if isHidingAny, !model.apps.isEmpty { appList.transition(.opacity) }
        }
        .animation(.settle(unless: reduceMotion), value: preferences.hiddenNuisances)
        .animation(.settle(unless: reduceMotion), value: model.apps)
        .animation(.settle(unless: reduceMotion), value: model.problems)
        .task {
            // An app that starts using the permission sends no event.
            while !Task.isCancelled {
                actions.refresh()
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    // MARK: - The switches

    private func title(_ nuisance: Nuisance) -> String {
        switch nuisance {
        case .overridePill: tr("隱藏「覆蓋系統與App防護」即時動態", "Hide the protection override Live Activity")
        case .overrideIcon: tr("隱藏「覆蓋系統與App防護」圖示", "Hide the protection override icon")
        }
    }

    private func isHidden(_ nuisance: Nuisance) -> Binding<Bool> {
        Binding { preferences.hiddenNuisances.contains(nuisance) || model.asking == nuisance } set: { actions.setHidden(nuisance, $0) }
    }

    private func note(_ nuisance: Nuisance) -> SettingNote? {
        if let problem = model.problems[nuisance] { return .problem(text(problem)) }
        guard nuisance == .overrideIcon, preferences.hiddenNuisances.contains(nuisance) else { return nil }
        let others = model.apps.filter { $0.isInUse && !isTrusted($0) }
        guard let first = others.first else { return nil }
        return .plain(others.count == 1
            ? tr("「\(first.name)」未勾選，圖示會留下。", "The icon stays while \(first.name) isn’t selected.")
            : tr("\(others.count) 個使用中的 App 未勾選，圖示會留下。", "The icon stays while \(others.count) apps in use aren’t selected."))
    }

    private func text(_ problem: NuisanceProblem) -> String {
        switch problem {
        case .noAccess: tr("尚未授權。", "Cheeks doesn’t have access.")
        case .unsupported: tr("這個 macOS 版本的設定無法使用。", "Cheeks can’t use this macOS version’s settings.")
        case .notSaved: tr("macOS 未接受變更。", "macOS didn’t accept the change.")
        case .ignored: tr("macOS 仍顯示圖示，已停止隱藏。", "macOS keeps showing the icon, so hiding is off.")
        case .notRestored: tr("未能恢復，重新開啟 Cheeks 會再試一次。", "It couldn’t be brought back. Reopen Cheeks to try again.")
        }
    }

    // MARK: - The apps

    private static let columns = Array(repeating: GridItem(.flexible(), spacing: Space.related), count: 2)

    private var rows: Int { (model.apps.count + Self.columns.count - 1) / Self.columns.count }

    private var appList: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            HStack(alignment: .firstTextBaseline) {
                Text(tr("隱藏這些 App 的提示", "Hide it for these apps"))
                    .font(.system(size: 13, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.related)
                Button(tr("全選", "Select all")) { preferences.trustedOverrideIDs = model.apps.map(\.id) }
                    .buttonStyle(.link)
                    .font(.system(size: 13))
                    .disabled(model.apps.allSatisfy(isTrusted))
            }
            ScrollView {
                LazyVGrid(columns: Self.columns, spacing: 0) {
                    ForEach(model.apps) { AppRow(app: $0, isOn: trust($0)) }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: CGFloat(min(rows, AppRow.visibleRows)) * AppRow.height)
        }
    }

    private func isTrusted(_ app: OverrideApp) -> Bool { preferences.trustedOverrideIDs.contains(app.id) }

    private func trust(_ app: OverrideApp) -> Binding<Bool> {
        Binding { isTrusted(app) } set: { isOn in
            let others = preferences.trustedOverrideIDs.filter { $0 != app.id }
            preferences.trustedOverrideIDs = isOn ? others + [app.id] : others
        }
    }
}

private struct AppRow: View {
    static let height: CGFloat = 28
    /// Enough for everyone at once. It only scrolls so that a very long list can't outgrow the screen.
    static let visibleRows = 10

    let app: OverrideApp
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 6) {
                icon.frame(width: 18, height: 18).accessibilityHidden(true)
                Text(app.name).font(.system(size: 13)).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 0)
            }
            .contentShape(.rect)
        }
        .toggleStyle(.checkbox)
        .help("\(app.name)\n\(app.id)")
        .frame(height: Self.height)
    }

    @ViewBuilder private var icon: some View {
        if let url = app.url {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable()
        } else {
            Image(systemName: "app.dashed").foregroundStyle(.secondary)
        }
    }
}
