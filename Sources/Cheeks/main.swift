// Cheeks: the menu bar, with room to breathe. Debug commands are handled before the app proper starts.
import AppKit
import CheeksSettings

let arguments = LaunchArguments(CommandLine.arguments)

if arguments.command == .dump {
    await DebugDump.run()
    exit(EXIT_SUCCESS)
}

if case .updatePreview(let folder) = arguments.command {
    _ = NSApplication.shared
    do {
        try UpdatePreview.save(to: folder).forEach { print("saved \($0.path)") }
        exit(EXIT_SUCCESS)
    } catch {
        print("Could not save the pictures: \(error.localizedDescription)")
        exit(EXIT_FAILURE)
    }
}

guard let instanceLock = InstanceLock.acquire() else {
    if arguments.command == .run {
        InstanceLock.askRunningInstanceToOpen()
        exit(EXIT_SUCCESS)
    }
    print("Cheeks is already running. Quit it before --self-check.")
    exit(EXIT_FAILURE)
}

let app = NSApplication.shared
let delegate = AppDelegate(arguments: arguments)
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
