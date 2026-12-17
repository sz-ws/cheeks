import Foundation

struct LaunchArguments {
    enum Command: Equatable {
        case run
        case dump
        /// Opens the shelf, saves it as a PNG, closes it. With `tidy`, also folds the bar and puts it back.
        case selfCheck(png: URL, tidy: Bool)
    }

    let command: Command

    init(_ arguments: [String]) {
        if arguments.contains("--dump") {
            command = .dump
        } else if let flag = arguments.firstIndex(of: "--self-check"), arguments.indices.contains(flag + 1) {
            command = .selfCheck(png: URL(filePath: arguments[flag + 1]), tidy: arguments.contains("--tidy"))
        } else {
            command = .run
        }
    }
}
