// The whole of Settings. The hamster is the window's anchor: its cheeks are the tidy switch's result.
import AppKit
import CheeksModel
import CheeksMark
import SwiftUI

struct SettingsView: View {
    @Bindable var preferences: Preferences
    let actions: SettingsActions
    @State private var recorder: ShortcutRecorder
    @State private var permission: PermissionWatch
    @State private var login: LoginSwitch
    @State private var checksForUpdates: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(preferences: Preferences, actions: SettingsActions, recorder: ShortcutRecorder? = nil, login: LoginSwitch? = nil) {
        self.preferences = preferences
        self.actions = actions
        _recorder = State(initialValue: recorder ?? ShortcutRecorder(preferences: preferences, register: actions.setHotKey))
        _permission = State(initialValue: PermissionWatch(actions: actions))
        _login = State(initialValue: login ?? LoginSwitch(actions: actions))
        _checksForUpdates = State(initialValue: actions.updates?.checksAutomatically() ?? false)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.apart) {
            VStack(alignment: .leading, spacing: 22) {
                header
                tidyRow
            }
            if !permission.isGranted { permissionRow.transition(.opacity) }
            VStack(alignment: .leading, spacing: Space.related) {
                shortcutRow
                loginRow
                if let updates = actions.updates { updateRow(updates) }
            }
            if let nuisances = actions.nuisances { NuisanceSection(preferences: preferences, actions: nuisances) }
            if !preferences.excludedIDs.isEmpty { hiddenIcons.transition(.opacity) }
        }
        .padding(.horizontal, Space.margin)
        .padding(.top, Space.top)
        .padding(.bottom, Space.margin)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .animation(.settle(unless: reduceMotion), value: permission.isGranted)
        .animation(.settle(unless: reduceMotion), value: preferences.excludedIDs)
        .task { await permission.waitUntilGranted() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in login.refresh() }
    }

    /// Tidying does nothing without permission, so the cheeks stay empty until it is granted.
    private var isStuffed: Bool { preferences.isTidy && permission.isGranted }

    private var header: some View {
        HStack(spacing: Space.related) {
            CheeksFace(fullness: isStuffed ? 1 : 0)
                .face(width: 96)
                .animation(.settle(unless: reduceMotion), value: isStuffed)
            VStack(alignment: .leading, spacing: 0) {
                Text("Cheeks").font(.system(size: 30, weight: .bold, design: .rounded))
                Text(isStuffed ? tr("頰囊塞滿", "Full") : tr("頰囊空著", "Empty"))
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                    .contentTransition(.opacity)
                    .animation(.fade, value: isStuffed)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var tidyRow: some View {
        SettingRow(
            title: tr("整理選單列", "Tidy the menu bar"),
            note: .plain(tr("系統圖示會留下。要保留其他圖示，在展開區將其拖到最上面一列。", "System icons stay. To keep others, drag them to the top row of the shelf."))
        ) {
            Toggle(tr("整理選單列", "Tidy the menu bar"), isOn: $preferences.isTidy).settingSwitch()
        }
    }

    private var permissionRow: some View {
        SettingRow(
            title: tr("Cheeks 讀不到選單列", "Cheeks can’t read the menu bar"),
            note: .problem(tr("需要開啟「\(PermissionWatch.paneName)」。", "Turn on \(PermissionWatch.paneName)."))
        ) {
            Button(permission.buttonTitle) { permission.ask() }
        }
    }

    private var shortcutRow: some View {
        SettingRow(title: tr("快速鍵", "Shortcut"), note: shortcutNote) {
            ShortcutField(recorder: recorder)
        }
    }

    private var shortcutNote: SettingNote {
        switch recorder.problem {
        case .needsModifier:
            .problem(tr("需要搭配 ⌘、⌃ 或 ⌥。", "Include ⌘, ⌃ or ⌥."))
        case .taken(let key) where key == recorder.current:
            .problem(tr("\(key.glyphs) 已由其他 App 使用。", "\(key.glyphs) is taken by another app."))
        case .taken(let key):
            .problem(takenNote(key))
        case nil where recorder.isRecording:
            .plain(tr("Esc 取消，Delete 移除。", "Esc cancels, Delete removes it."))
        case nil:
            .plain(tr("在任何 App 中展開選單列。", "Opens the shelf from any app."))
        }
    }

    private func takenNote(_ key: HotKey) -> String {
        guard let kept = recorder.current?.glyphs else {
            return tr("\(key.glyphs) 已由其他 App 使用。", "\(key.glyphs) is taken by another app.")
        }
        return tr("\(key.glyphs) 已由其他 App 使用，維持 \(kept)。", "\(key.glyphs) is taken by another app. Kept \(kept).")
    }

    private var loginRow: some View {
        SettingRow(
            title: tr("登入時開啟", "Open at login"),
            note: login.problem.map { .problem(tr("macOS 未接受變更：\($0)", "macOS refused: \($0)")) }
        ) {
            Toggle(tr("登入時開啟", "Open at login"), isOn: Binding { login.isOn } set: { login.set($0) }).settingSwitch()
        }
        .animation(.settle(unless: reduceMotion), value: login.problem)
    }

    private func updateRow(_ updates: UpdateActions) -> some View {
        SettingRow(
            title: tr("自動檢查更新", "Check for updates automatically"),
            note: .plain(tr("目前版本 \(updates.version)", "Version \(updates.version)"))
        ) {
            Toggle(tr("自動檢查更新", "Check for updates automatically"), isOn: Binding { checksForUpdates } set: {
                checksForUpdates = $0
                updates.setChecksAutomatically($0)
            }).settingSwitch()
        }
    }

    private var hiddenIcons: some View {
        HiddenIconList(ids: preferences.excludedIDs, name: actions.nameForID) { id in
            preferences.excludedIDs = preferences.excludedIDs.filter { $0 != id }
        }
    }
}
