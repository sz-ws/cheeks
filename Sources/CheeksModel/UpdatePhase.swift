// An update, from the question to the restart, as the window shows it.
// Nothing of Sparkle here: its callbacks are translated into these.
import Foundation

public struct UpdateOffer: Equatable, Sendable {
    public let version: String
    /// Already in the reader's language. Nil when the release said nothing.
    public let notes: String?
    /// Fetched earlier in the background: taking it needs only a restart.
    public let isDownloaded: Bool

    public init(version: String, notes: String?, isDownloaded: Bool) {
        self.version = version
        self.notes = notes
        self.isDownloaded = isDownloaded
    }
}

/// What the person can say back, by button or by closing the window.
public enum UpdateAnswer: Equatable, Sendable { case install, later, skip, cancel, acknowledge }

public enum UpdatePhase: Equatable, Sendable {
    case checking
    case found(UpdateOffer)
    /// `expected` is what the server announced, which may be nothing or wrong.
    case downloading(received: UInt64, expected: UInt64)
    case preparing
    case installing
    case upToDate
    case failed(String)

    /// How full the cheeks are: how much of the update is in them.
    public var fullness: Double {
        switch self {
        case .checking, .upToDate, .failed: 0
        case .found(let offer): offer.isDownloaded ? 1 : 0
        case .downloading(let received, let expected): expected == 0 ? 0 : min(1, Double(received) / Double(expected))
        case .preparing, .installing: 1
        }
    }

    /// Closing the window is an answer too. Nil where there is nothing left to decide and the work goes on.
    public var closeAnswer: UpdateAnswer? {
        switch self {
        case .checking, .downloading: .cancel
        case .found: .later
        case .preparing, .installing: nil
        case .upToDate, .failed: .acknowledge
        }
    }

    /// More of the download arrived. A server that announced too little is corrected rather than believed.
    public func receiving(_ length: UInt64) -> UpdatePhase {
        guard case .downloading(let received, let expected) = self else { return self }
        let total = received + length
        return .downloading(received: total, expected: expected == 0 ? 0 : max(expected, total))
    }

    public func expecting(_ length: UInt64) -> UpdatePhase {
        guard case .downloading(let received, _) = self else { return self }
        return .downloading(received: received, expected: length == 0 ? 0 : max(length, received))
    }

    /// "1.2 / 2.8 MB", or "1.2 MB" when the size was never announced. Nil outside a download.
    public var downloadedText: String? {
        guard case .downloading(let received, let expected) = self else { return nil }
        let megabytes = { (bytes: UInt64) in String(format: "%.1f", Double(bytes) / 1_000_000) }
        return expected == 0 ? "\(megabytes(received)) MB" : "\(megabytes(received)) / \(megabytes(expected)) MB"
    }
}

public enum UpdateNotes {
    /// Notes are written once for both languages, Chinese first, with a line of --- between them.
    /// Notes without that line are for everyone. HTML is left out: the window shows text, not a web page.
    public static func pick(from text: String?, format: String?, language: Language = .current) -> String? {
        guard let text, format?.lowercased() != "html" else { return nil }
        let parts = text
            .split(separator: "\n", omittingEmptySubsequences: false)
            .split(whereSeparator: { $0.trimmingCharacters(in: .whitespaces) == "---" })
            .map { $0.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard let first = parts.first else { return nil }
        return language == .english && parts.count > 1 ? parts[1] : first
    }
}
