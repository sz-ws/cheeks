// A setting: its name and one note on the left, its control on the right.
import SwiftUI

enum SettingNote: Equatable {
    case plain(String)
    case problem(String)
}

struct SettingRow<Control: View>: View {
    let title: String
    let note: SettingNote?
    @ViewBuilder let control: Control

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.related) {
            VStack(alignment: .leading, spacing: Space.tight) {
                Text(title).font(.system(size: 14, weight: .semibold))
                if let note { NoteText(note: note) }
            }
            // The control's label already says the title.
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            control
        }
    }
}

private struct NoteText: View {
    let note: SettingNote

    var body: some View {
        Group {
            switch note {
            case .plain(let text): Text(text).foregroundStyle(.secondary)
            case .problem(let text): Text("\(Text(Image(systemName: "exclamationmark.circle.fill")).foregroundStyle(.red)) \(text)")
            }
        }
        .font(.system(size: 12))
        .fixedSize(horizontal: false, vertical: true)
    }
}

extension Toggle {
    func settingSwitch() -> some View { toggleStyle(.switch).labelsHidden() }
}
