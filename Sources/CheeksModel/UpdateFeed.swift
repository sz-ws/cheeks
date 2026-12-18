// Whether this build can update itself. Only a release build names a feed and the key its updates are signed with,
// so a build made for development never replaces itself with a release.
import Foundation

public enum UpdateFeed {
    public static let feedKey = "SUFeedURL"
    public static let publicKeyKey = "SUPublicEDKey"

    /// `info` is the app's Info.plist. Plain http is only for rehearsing an update against a server on this Mac.
    public static func isConfigured(_ info: [String: Any]) -> Bool {
        guard let feed = info[feedKey] as? String, let url = URL(string: feed), let host = url.host else { return false }
        let isRehearsal = url.scheme == "http" && ["localhost", "127.0.0.1"].contains(host)
        guard url.scheme == "https" || isRehearsal else { return false }
        guard let key = info[publicKeyKey] as? String, Data(base64Encoded: key)?.count == 32 else { return false }
        return true
    }
}
