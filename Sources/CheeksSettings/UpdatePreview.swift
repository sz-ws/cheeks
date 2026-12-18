// Every state of the update window as a picture, for looking at them without waiting for a real update.
import AppKit
import CheeksModel
import SwiftUI

@MainActor
public enum UpdatePreview {
    private static let notes = tr(
        "展開區可以用方向鍵移動。\n\n- 修正外接螢幕上位置偏移\n- 整理選單列的速度更快",
        "The shelf can be moved through with the arrow keys.\n\n- Fixes the shelf sitting off on an external display\n- Tidying the menu bar is faster")

    private static var samples: [(name: String, phases: [UpdatePhase])] {
        let offer = UpdateOffer(version: "0.2.0", notes: notes, isDownloaded: false)
        return [
            ("1-checking", [.checking]),
            ("2-found", [.found(offer)]),
            ("3-downloading", [.found(offer), .downloading(received: 1_240_000, expected: 2_843_677)]),
            ("4-preparing", [.found(offer), .preparing]),
            ("5-installing", [.found(offer), .installing]),
            ("6-downloaded", [.found(UpdateOffer(version: "0.2.0", notes: nil, isDownloaded: true))]),
            ("7-up-to-date", [.upToDate]),
            ("8-failed", [.failed(tr("無法連線到更新伺服器。請確認網路後再試一次。", "The update server can’t be reached. Check your connection and try again."))]),
        ]
    }

    /// Returns the files written, light and dark for each state.
    public static func save(to directory: URL) throws -> [URL] {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var written: [URL] = []
        for appearance in [NSAppearance.Name.aqua, .darkAqua] {
            for sample in samples {
                let model = UpdateModel(currentVersion: "0.1.0")
                sample.phases.forEach(model.show)
                let url = directory.appending(path: "\(sample.name)-\(appearance == .aqua ? "light" : "dark").png")
                try picture(of: model, appearance: appearance).write(to: url)
                written.append(url)
            }
        }
        return written
    }

    private static func picture(of model: UpdateModel, appearance: NSAppearance.Name) throws -> Data {
        let window = PlainWindow(title: "", autosaveName: "", content: UpdateView(model: model)) {}
        window.appearance = NSAppearance(named: appearance)
        // The notes measure themselves on the first pass and the window follows on the next.
        for _ in 0..<3 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
            window.contentView?.layoutSubtreeIfNeeded()
        }
        guard let data = window.picture() else { throw CocoaError(.fileWriteUnknown) }
        return data
    }
}
