// The three beats of the first run and the state of the scene above the text.
import Observation
import SwiftUI

@MainActor @Observable
final class WelcomeModel {
    enum Beat { case whatItDoes, permission, ready }

    var beat: Beat
    /// How many sample icons are in the cheeks.
    var eaten: Int
    let samples: [BarSample]
    let permission: PermissionWatch

    init(actions: SettingsActions, samples: [BarSample], beat: Beat = .whatItDoes, eaten: Int = 0) {
        self.samples = samples
        self.beat = beat
        self.eaten = eaten
        permission = PermissionWatch(actions: actions)
    }

    var fullness: CGFloat { samples.isEmpty ? 1 : CGFloat(eaten) / CGFloat(samples.count) }
    var isFull: Bool { eaten == samples.count }

    /// Plays once. Moving on early simply finishes the meal.
    func eat(reduceMotion: Bool) async {
        guard beat == .whatItDoes, !isFull else { return }
        try? await Task.sleep(for: .seconds(0.8))
        while beat == .whatItDoes, !isFull, !Task.isCancelled {
            withAnimation(.settle(unless: reduceMotion)) { eaten = reduceMotion ? samples.count : eaten + 1 }
            try? await Task.sleep(for: .seconds(0.24))
        }
    }

    func leaveIntroduction(reduceMotion: Bool) {
        withAnimation(.settle(unless: reduceMotion)) {
            eaten = samples.count
            beat = permission.isGranted ? .ready : .permission
        }
    }

    func waitForPermission(reduceMotion: Bool) async {
        await permission.waitUntilGranted()
        guard beat == .permission, permission.isGranted else { return }
        withAnimation(.settle(unless: reduceMotion)) { beat = .ready }
    }

    /// The last beat: the bar opens downward once, the way the real one will.
    func openOnce(reduceMotion: Bool) async {
        try? await Task.sleep(for: .seconds(0.5))
        guard beat == .ready, isFull, !Task.isCancelled else { return }
        toggleShelf(reduceMotion: reduceMotion)
    }

    func toggleShelf(reduceMotion: Bool) {
        withAnimation(.settle(unless: reduceMotion)) { eaten = isFull ? 0 : samples.count }
    }
}
