import SwiftUI

struct AppChromeBackground: View {
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        ZStack {
            backgroundGradient
            RadialGradient(
                colors: [Color.appAccent.opacity(0.14), Color.clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 320
            )
            .blendMode(.plusLighter)
            Canvas { context, size in
                let step: CGFloat = 28
                var path = Path()
                var x: CGFloat = 0
                while x <= size.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x + size.height, y: size.height))
                    x += step
                }
                let opacity = progress.accessibilityHighContrast ? 0.12 : 0.06
                context.stroke(path, with: .color(.appAccent.opacity(opacity)), lineWidth: 1)
            }
            .allowsHitTesting(false)
        }
    }

    private var backgroundGradient: LinearGradient {
        switch progress.themeVariant {
        case .ocean:
            return LinearGradient(
                colors: [.appBackground, Color.appSurface.opacity(0.55)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .dusk:
            return LinearGradient(
                colors: [Color.appSurface.opacity(0.95), Color.appBackground.opacity(0.85)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .pulse:
            return LinearGradient(
                colors: [Color.appBackground.opacity(0.95), Color.appAccent.opacity(0.28)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
    }
}

struct ScrollableContainer<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ZStack {
            AppChromeBackground().ignoresSafeArea()
            ScrollView(.vertical, showsIndicators: false) {
                content
                    .frame(maxWidth: .infinity, alignment: .top)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 8)
            }
        }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct AppButtonModifier: ViewModifier {
    let isProminent: Bool

    func body(content: Content) -> some View {
        content
            .font(.headline)
            .foregroundStyle(Color.appTextPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 44)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: isProminent
                                ? [Color.appPrimary, Color.appAccent.opacity(0.92)]
                                : [Color.appSurface, Color.appBackground.opacity(0.65)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        isProminent ? Color.appAccent.opacity(0.35) : Color.appAccent.opacity(0.18),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.appBackground.opacity(isProminent ? 0.28 : 0.2), radius: 8, x: 0, y: 5)
            .shadow(color: Color.appTextPrimary.opacity(0.08), radius: 1, x: 0, y: 1)
    }
}

struct AppDepthCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var emphasis: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: emphasis
                                ? [Color.appSurface.opacity(0.96), Color.appBackground.opacity(0.78)]
                                : [Color.appSurface.opacity(0.9), Color.appBackground.opacity(0.66)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.appAccent.opacity(emphasis ? 0.26 : 0.16), lineWidth: 1)
            )
            .shadow(color: Color.appBackground.opacity(0.22), radius: 8, x: 0, y: 5)
            .shadow(color: Color.appTextPrimary.opacity(0.06), radius: 1, x: 0, y: 1)
    }
}

extension View {
    func appProminentButton() -> some View {
        modifier(AppButtonModifier(isProminent: true))
    }

    func appSecondaryButton() -> some View {
        modifier(AppButtonModifier(isProminent: false))
    }

    func appDepthCard(cornerRadius: CGFloat = 16, emphasis: Bool = false) -> some View {
        modifier(AppDepthCardModifier(cornerRadius: cornerRadius, emphasis: emphasis))
    }
}
