import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var progress: ProgressStore
    @State private var page = 0
    @State private var appeared = false

    private let pages: [(title: String, subtitle: String, kind: OnboardingArtKind)] = [
        (
            "Tap Notes",
            "Quickly tap on falling notes to play the music.",
            .tapNotes
        ),
        (
            "Earn Stars",
            "Complete melodies accurately to earn STARS ⭐ as rewards.",
            .stars
        ),
        (
            "Start Playing",
            "Dive into a world of music and rhythm!",
            .ready
        )
    ]

    var body: some View {
        ZStack {
            AppChromeBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { idx in
                        OnboardingPage(
                            title: pages[idx].title,
                            subtitle: pages[idx].subtitle,
                            kind: pages[idx].kind,
                            appeared: appeared,
                            reduceMotion: progress.accessibilityReduceMotion
                        )
                        .tag(idx)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.3), value: page)

                VStack(spacing: 0) {
                    OnboardingDots(
                        count: pages.count,
                        current: page,
                        reduceMotion: progress.accessibilityReduceMotion
                    )

                    Button(action: advance) {
                        Text(page < pages.count - 1 ? "Next" : "Get Started")
                            .frame(maxWidth: .infinity)
                            .appProminentButton()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 12)
                }
                .padding(.top, 4)
                .background(
                    LinearGradient(
                        colors: [
                            Color.appBackground.opacity(0),
                            Color.appBackground.opacity(0.45),
                            Color.appSurface.opacity(0.35)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .allowsHitTesting(false)
                )
            }
        }
        .onAppear {
            if progress.accessibilityReduceMotion {
                appeared = true
            } else {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                    appeared = true
                }
            }
        }
    }

    private func advance() {
        HapticKit.buttonTap()
        if page < pages.count - 1 {
            withAnimation(.easeInOut(duration: 0.3)) {
                page += 1
            }
        } else {
            HapticKit.majorAction()
            progress.setHasSeenOnboarding(true)
        }
    }
}

// MARK: - Dots

private struct OnboardingDots: View {
    let count: Int
    let current: Int
    let reduceMotion: Bool

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0 ..< count, id: \.self) { idx in
                ZStack {
                    if idx == current {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color.appPrimary, Color.appAccent.opacity(0.92)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: 28, height: 10)
                            .shadow(color: Color.appPrimary.opacity(0.35), radius: 6, x: 0, y: 2)
                    } else {
                        Circle()
                            .fill(Color.appSurface.opacity(0.65))
                            .overlay(
                                Circle()
                                    .stroke(Color.appAccent.opacity(0.22), lineWidth: 1)
                            )
                            .frame(width: 9, height: 9)
                    }
                }
                .animation(reduceMotion ? .none : .spring(response: 0.4, dampingFraction: 0.72), value: current)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 18)
        .background(
            Capsule()
                .fill(Color.appBackground.opacity(0.4))
                .overlay(
                    Capsule()
                        .stroke(Color.appAccent.opacity(0.15), lineWidth: 1)
                )
        )
    }
}

// MARK: - Page

private enum OnboardingArtKind {
    case tapNotes
    case stars
    case ready
}

private struct OnboardingPage: View {
    let title: String
    let subtitle: String
    let kind: OnboardingArtKind
    let appeared: Bool
    let reduceMotion: Bool

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 20) {
                Spacer(minLength: 8)

                OnboardingIllustration(kind: kind, reduceMotion: reduceMotion)
                    .frame(height: 268)

                VStack(spacing: 10) {
                    Text(title)
                        .font(.largeTitle.bold())
                        .foregroundStyle(Color.appTextPrimary)
                        .multilineTextAlignment(.center)
                        .shadow(color: Color.appBackground.opacity(0.45), radius: 2, x: 0, y: 1)

                    Text(subtitle)
                        .font(.body)
                        .foregroundStyle(Color.appTextSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 6)
                }
                .padding(.vertical, 14)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .appDepthCard(cornerRadius: 18, emphasis: false)

                Spacer(minLength: 28)
            }
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
        }
        .scaleEffect(appeared ? 1 : (reduceMotion ? 1 : 0.94))
        .opacity(appeared ? 1 : (reduceMotion ? 1 : 0))
        .animation(reduceMotion ? .none : .spring(response: 0.52, dampingFraction: 0.74), value: appeared)
    }
}

// MARK: - Illustration

private struct OnboardingIllustration: View {
    let kind: OnboardingArtKind
    let reduceMotion: Bool

    @State private var miniTapCount = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                Group {
                    switch kind {
                    case .tapNotes:
                        OnboardingTapArt(reduceMotion: reduceMotion)
                    case .stars:
                        OnboardingStarsArt(reduceMotion: reduceMotion)
                    case .ready:
                        OnboardingReadyArt(reduceMotion: reduceMotion)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(14)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .appDepthCard(cornerRadius: 22, emphasis: true)

            if kind == .ready {
                VStack(spacing: 0) {
                    Button {
                        HapticKit.buttonTap()
                        miniTapCount += 1
                    } label: {
                        Text(miniTapCount >= 3 ? "Great Timing!" : "Try Mini Tap")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.appTextPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(minHeight: 44)
                            .appProminentButton()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
        }
    }
}

// MARK: - Canvas art — Tap Notes

private struct OnboardingTapArt: View {
    let reduceMotion: Bool

    var body: some View {
        Group {
            if reduceMotion {
                OnboardingTapCanvas(time: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 22, paused: false)) { timeline in
                    OnboardingTapCanvas(time: timeline.date.timeIntervalSinceReferenceDate)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct OnboardingTapCanvas: View {
    let time: TimeInterval

    var body: some View {
        Canvas { context, size in
            let staffY = stride(from: size.height * 0.26, through: size.height * 0.7, by: size.height * 0.11)
            for y in staffY {
                var p = Path()
                p.move(to: CGPoint(x: 20, y: y))
                p.addLine(to: CGPoint(x: size.width - 20, y: y))
                context.stroke(p, with: .color(.appAccent.opacity(0.42)), lineWidth: 1.1)
            }

            let zone = CGRect(x: size.width * 0.18, y: size.height * 0.62, width: size.width * 0.64, height: 20)
            let zonePath = RoundedRectangle(cornerRadius: 10, style: .continuous).path(in: zone)
            context.fill(zonePath, with: .color(.appPrimary.opacity(0.12)))
            context.stroke(zonePath, with: .color(.appAccent.opacity(0.85)), lineWidth: 2)

            let tracks: [(CGFloat, CGFloat)] = [(0.3, 0), (0.52, 0.33), (0.72, 0.66)]
            for (xFrac, phase) in tracks {
                let x = size.width * xFrac
                let travel = size.height * 0.52
                let speed: CGFloat = 56
                let y = (CGFloat(time) * speed + phase * travel)
                    .truncatingRemainder(dividingBy: travel + 40) + size.height * 0.12
                let head = CGRect(x: x - 10, y: y, width: 20, height: 20)
                context.fill(Circle().path(in: head), with: .color(.appPrimary))
                context.stroke(Circle().path(in: head), with: .color(.appAccent.opacity(0.45)), lineWidth: 2)
                var stem = Path()
                stem.move(to: CGPoint(x: x + 8, y: y - 8))
                stem.addLine(to: CGPoint(x: x + 8, y: y - 44))
                context.stroke(stem, with: .color(.appAccent.opacity(0.9)), lineWidth: 2)
            }
        }
    }
}

// MARK: - Stars

private struct OnboardingStarsArt: View {
    let reduceMotion: Bool

    var body: some View {
        Group {
            if reduceMotion {
                OnboardingStarsCanvas(time: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 18, paused: false)) { timeline in
                    OnboardingStarsCanvas(time: timeline.date.timeIntervalSinceReferenceDate)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct OnboardingStarsCanvas: View {
    let time: TimeInterval

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let ring = Circle().path(in: CGRect(x: center.x - 62, y: center.y - 62, width: 124, height: 124))
            context.stroke(ring, with: .color(.appPrimary.opacity(0.45)), lineWidth: 3)
            context.stroke(ring, with: .color(.appAccent.opacity(0.25)), lineWidth: 6)

            for i in 0 ..< 5 {
                let base = CGFloat(i) / 5.0 * .pi * 2
                let breathe = CGFloat(1 + 0.06 * sin(time * 2.2 + Double(i) * 0.6))
                let r: CGFloat = (58 + CGFloat(i % 2) * 10) * breathe
                let p = CGPoint(
                    x: center.x + cos(base + CGFloat(time * 0.35)) * r * 0.22,
                    y: center.y + sin(base + CGFloat(time * 0.35)) * r * 0.18
                )
                let path = starPath(center: p, radius: 15 - CGFloat(i % 2) * 2)
                context.fill(path, with: .color(.appAccent.opacity(0.88 - 0.08 * Double(i))))
                context.stroke(path, with: .color(.appPrimary.opacity(0.35)), lineWidth: 1)
            }
        }
    }

    private func starPath(center: CGPoint, radius: CGFloat) -> Path {
        var path = Path()
        let pointCount = 5
        for i in 0 ..< (pointCount * 2) {
            let angle = CGFloat(i) * .pi / CGFloat(pointCount) - .pi / 2
            let r = i % 2 == 0 ? radius : radius * 0.45
            let pt = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Ready / waves

private struct OnboardingReadyArt: View {
    let reduceMotion: Bool

    var body: some View {
        Group {
            if reduceMotion {
                OnboardingReadyCanvas(time: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 20, paused: false)) { timeline in
                    OnboardingReadyCanvas(time: timeline.date.timeIntervalSinceReferenceDate)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct OnboardingReadyCanvas: View {
    let time: TimeInterval

    var body: some View {
        Canvas { context, size in
            for w in 0 ..< 3 {
                var wavePath = Path()
                let baseY = size.height * 0.56 + CGFloat(w) * 14
                wavePath.move(to: CGPoint(x: 16, y: baseY))
                for x in stride(from: CGFloat(16), through: size.width - 16, by: 8) {
                    let wobble = sin(Double(x / 36) + time * (1.5 + Double(w) * 0.2))
                    let y = baseY + CGFloat(wobble) * (7 - CGFloat(w))
                    wavePath.addLine(to: CGPoint(x: x, y: y))
                }
                context.stroke(
                    wavePath,
                    with: .color(.appAccent.opacity(0.45 + 0.1 * Double(w))),
                    lineWidth: 2
                )
            }

            let orbs: [(CGFloat, CGFloat, CGFloat)] = [
                (0.26, 0.3, 13),
                (0.58, 0.34, 11),
                (0.42, 0.44, 9)
            ]
            for (xf, yf, r) in orbs {
                let ox = size.width * xf + CGFloat(sin(time * 1.8 + Double(yf) * 4) * 5)
                let oy = size.height * yf + CGFloat(cos(time * 1.5 + Double(xf) * 4) * 4)
                let rect = CGRect(x: ox - r, y: oy - r, width: r * 2, height: r * 2)
                let g = Gradient(colors: [Color.appPrimary, Color.appAccent.opacity(0.85)])
                context.fill(
                    Circle().path(in: rect),
                    with: .radialGradient(
                        g,
                        center: CGPoint(x: ox - r * 0.2, y: oy - r * 0.2),
                        startRadius: 0,
                        endRadius: r * 1.3
                    )
                )
                context.stroke(Circle().path(in: rect), with: .color(.appTextPrimary.opacity(0.2)), lineWidth: 1)
            }
        }
    }
}
