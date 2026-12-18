// What the update window shows and what the person answered. Whoever runs the update sets the phase and listens.
import CheeksModel
import Observation

@MainActor @Observable
public final class UpdateModel {
    public private(set) var phase: UpdatePhase = .checking
    /// Kept after the offer is taken, so the window still says which version is on its way.
    public private(set) var offer: UpdateOffer?
    public let currentVersion: String
    @ObservationIgnored public var onAnswer: (UpdateAnswer) -> Void = { _ in }

    public init(currentVersion: String) { self.currentVersion = currentVersion }

    public func show(_ phase: UpdatePhase) {
        switch phase {
        case .found(let offer): self.offer = offer
        case .checking, .upToDate, .failed: offer = nil
        case .downloading, .preparing, .installing: break
        }
        self.phase = phase
    }

    func answer(_ answer: UpdateAnswer) { onAnswer(answer) }

    func windowDidClose() {
        if let answer = phase.closeAnswer { onAnswer(answer) }
    }
}
