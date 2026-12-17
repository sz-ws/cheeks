// One Cheeks at a time. A file lock rather than a running-app lookup: it is atomic, works for a binary
// started from a terminal, and the kernel drops it even after a crash.
import Foundation

struct InstanceLock {
    static let openShelfNotification = Notification.Name("com.kuosuko.Cheeks.openShelf")

    private let descriptor: Int32

    /// Nil when another instance holds the lock. The lock lasts until the process exits.
    static func acquire() -> InstanceLock? {
        let path = FileManager.default.temporaryDirectory.appending(path: "com.kuosuko.Cheeks.lock").path
        let descriptor = open(path, O_CREAT | O_RDWR | O_CLOEXEC, 0o600)
        guard descriptor >= 0 else {
            // Refusing to start over an unwritable temp folder would be worse than a rare second hamster.
            Log.app.error("Could not open the instance lock: errno \(errno)")
            return InstanceLock(descriptor: -1)
        }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            close(descriptor)
            return nil
        }
        return InstanceLock(descriptor: descriptor)
    }

    static func askRunningInstanceToOpen() {
        DistributedNotificationCenter.default().postNotificationName(openShelfNotification, object: nil, userInfo: nil, deliverImmediately: true)
    }
}
