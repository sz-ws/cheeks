import Foundation

struct LaunchArguments {
    enum Command: Equatable {
        case run
        case dump
        /// Opens the shelf, saves it as a PNG, closes it. With `tidy`, also folds the bar and puts it back.
        case selfCheck(png: URL, tidy: Bool)
        /// Saves every state of the update window into a folder, as pictures.
        case updatePreview(folder: URL)
    }

    let command: Command
    /// For rehearsing an update with no hand on the mouse: takes whatever update is offered,
    /// and saves a picture of the window into this folder first.
    let updateRehearsal: URL?

    init(_ arguments: [String]) {
        if let flag = arguments.firstIndex(of: "--accept-update"), arguments.indices.contains(flag + 1) {
            updateRehearsal = URL(filePath: arguments[flag + 1])
        } else {
            updateRehearsal = nil
        }
        if arguments.contains("--dump") {
            command = .dump
        } else if let flag = arguments.firstIndex(of: "--self-check"), arguments.indices.contains(flag + 1) {
            command = .selfCheck(png: URL(filePath: arguments[flag + 1]), tidy: arguments.contains("--tidy"))
        } else if let flag = arguments.firstIndex(of: "--update-preview"), arguments.indices.contains(flag + 1) {
            command = .updatePreview(folder: URL(filePath: arguments[flag + 1]))
        } else {
            command = .run
        }
    }
}
