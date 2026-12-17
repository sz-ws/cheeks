// Cheeks: the menu bar, with room to breathe. Debug commands are handled before the app proper starts.
import AppKit

let arguments = LaunchArguments(CommandLine.arguments)

if arguments.command == .dump {
    await DebugDump.run()
    exit(EXIT_SUCCESS)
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
