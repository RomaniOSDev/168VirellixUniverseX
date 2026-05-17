import AudioToolbox
import SwiftUI
import UIKit

struct RedFlashOverlay: ViewModifier {
    let trigger: UUID

    @State private var opacity: Double = 0

    func body(content: Content) -> some View {
        content
            .overlay {
                Color.red.opacity(opacity)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
            .onChange(of: trigger) { _ in
                opacity = 0.6
                withAnimation(.easeInOut(duration: 0.3)) {
                    opacity = 0
                }
            }
    }
}

extension View {
    func redFlash(trigger: UUID) -> some View {
        modifier(RedFlashOverlay(trigger: trigger))
    }
}

enum GameSounds {
    static func success() {
        AudioServicesPlaySystemSound(1057)
    }

    static func fail() {
        AudioServicesPlaySystemSound(1521)
    }
}
