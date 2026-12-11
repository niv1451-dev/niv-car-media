import NivCarMediaCore
import UIKit

@MainActor
final class HapticFeedback: FeedbackPlaying {
    private let generator = UIImpactFeedbackGenerator(style: .medium)

    func playTap() {
        generator.impactOccurred()
    }
}
