import UIKit

enum HapticKit {
    private static let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private static let mediumImpact = UIImpactFeedbackGenerator(style: .medium)

    static func buttonTap() {
        lightImpact.prepare()
        lightImpact.impactOccurred()
    }

    static func majorAction() {
        mediumImpact.prepare()
        mediumImpact.impactOccurred()
    }

    static func interactionMedium() {
        mediumImpact.prepare()
        mediumImpact.impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func starEarned() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
