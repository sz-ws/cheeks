// The hamster and the icons. One face and one set of icons for all three beats:
// only their places change, so the eye can follow each icon in and out of the cheeks.
import AppKit
import CheeksMark
import CheeksModel
import SwiftUI

struct WelcomeScene: View {
    let model: WelcomeModel
    let width: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    private static let icon: CGFloat = 32
    private static let pitch: CGFloat = 46

    static func height(for beat: WelcomeModel.Beat) -> CGFloat {
        switch beat {
        case .whatItDoes: faceSize(for: beat).height
        case .permission: faceSize(for: beat).height
        case .ready: faceSize(for: beat).height + Space.related + icon
        }
    }

    private static func faceSize(for beat: WelcomeModel.Beat) -> CGSize {
        let width: CGFloat = beat == .permission ? 76 : 116
        return CGSize(width: width, height: width * 18 / 22)
    }

    var body: some View {
        let face = Self.faceSize(for: model.beat)
        ZStack(alignment: .topLeading) {
            ForEach(Array(model.samples.enumerated()), id: \.element.id) { index, sample in
                let isInside = isEaten(index)
                Image(nsImage: sample.image)
                    .resizable().scaledToFit()
                    .frame(width: Self.icon, height: Self.icon)
                    .scaleEffect(isInside && !reduceMotion ? 0.3 : 1)
                    .opacity(isInside ? 0 : 1)
                    .position(isInside && !reduceMotion ? mouth : home(index))
                    .accessibilityHidden(true)
            }
            hamster
                .frame(width: face.width, height: face.height)
                .offset(x: faceX)
        }
        .frame(width: width, height: Self.height(for: model.beat), alignment: .topLeading)
    }

    @ViewBuilder private var hamster: some View {
        let face = CheeksFace(fullness: model.fullness)
        if model.beat == .ready {
            Button { model.toggleShelf(reduceMotion: reduceMotion) } label: {
                face.contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .scaleEffect(isHovered ? 1.03 : 1)
            .onHover { hovering in withAnimation(.hover) { isHovered = hovering } }
            .accessibilityLabel(tr("倉鼠", "Hamster"))
            .accessibilityValue(model.eaten > 0 ? tr("已收起", "Icons tucked") : tr("已展開", "Icons showing"))
            .accessibilityHint(tr("試著展開或收起圖示", "Try opening and closing the icons"))
        } else {
            face
        }
    }

    // MARK: - Places

    /// The face starts at the right end, like its place in the menu bar, and eats its way to the left.
    private var faceX: CGFloat {
        guard model.beat == .whatItDoes else { return 0 }
        return (width - Self.faceSize(for: .whatItDoes).width) * (1 - model.fullness)
    }

    private var mouth: CGPoint {
        let face = Self.faceSize(for: model.beat)
        return CGPoint(x: faceX + face.width / 2, y: face.height * 0.64)
    }

    /// Before the meal the icons stand in line with the mouth; at the end they hang below the face.
    private func home(_ index: Int) -> CGPoint {
        let x = Self.icon / 2 + CGFloat(index) * Self.pitch
        let face = Self.faceSize(for: model.beat)
        return CGPoint(x: x, y: model.beat == .ready ? face.height + Space.related + Self.icon / 2 : face.height * 0.64)
    }

    /// Nearest to the hamster goes first.
    private func isEaten(_ index: Int) -> Bool { index >= model.samples.count - model.eaten }
}
