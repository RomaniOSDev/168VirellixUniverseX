import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var progress: ProgressStore

    private let widgetColumns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ScrollableContainer {
            VStack(alignment: .leading, spacing: 14) {
                AppSectionCard(
                    title: "Rhythm Dashboard",
                    subtitle: "Track your momentum and jump into your next musical run."
                ) {
                    HomeHeroIllustration()
                        .frame(height: 168)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                AppSectionCard(title: "Widgets", subtitle: "Your key stats at a glance.") {
                    HomeWidgetsAccentStrip()
                        .frame(height: 38)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .padding(.bottom, 2)

                    LazyVGrid(columns: widgetColumns, spacing: 10) {
                        DashboardMetricCell(title: "Total Stars", value: "\(progress.totalStarsEarned)", icon: "star.fill")
                        DashboardMetricCell(title: "Activities", value: "\(progress.totalActivitiesPlayed)", icon: "music.note.list")
                        DashboardMetricCell(title: "Streak", value: "\(progress.streakCount) days", icon: "flame.fill")
                        DashboardMetricCell(title: "Play Time", value: progress.formattedPlayTime(), icon: "clock.fill")
                    }
                }

                AppSectionCard(title: "Daily Challenges", subtitle: "Complete tasks and claim STARS.") {
                    ForEach(progress.dailyChallenges.prefix(3)) { item in
                        VStack(spacing: 8) {
                            ChallengeProgressCell(
                                title: item.title,
                                detail: item.description,
                                progress: min(1.0, Double(item.progress) / Double(max(1, item.target))),
                                trailing: "\(item.progress)/\(item.target)"
                            )
                            HStack {
                                AppTag(text: "+\(item.rewardStars)⭐", isActive: true)
                                Spacer()
                                if item.claimed {
                                    AppTag(text: "Claimed", isActive: false)
                                } else if item.isComplete {
                                    Button("Claim Reward") {
                                        HapticKit.buttonTap()
                                        let reward = progress.claimChallenge(id: item.id)
                                        if reward > 0 { HapticKit.starEarned() }
                                    }
                                    .appSecondaryButton()
                                    .buttonStyle(PrimaryButtonStyle())
                                }
                            }
                        }
                    }
                }

                AppSectionCard(title: "Quick Launch", subtitle: "Open an activity with one tap.") {
                    VStack(spacing: 10) {
                        ForEach(ActivityId.allCases) { activity in
                            NavigationLink {
                                ActivityLevelsView(activity: activity)
                            } label: {
                                HomeActivityTile(activity: activity)
                            }
                            .buttonStyle(PrimaryButtonStyle())
                        }
                    }
                }

                AppSectionCard(title: "Local Top Scores", subtitle: "Best normal runs on this device.") {
                    ForEach(ActivityId.allCases) { activity in
                        let rows = progress.topLeaderboard(for: activity, difficulty: .normal, limit: 1)
                        HStack {
                            HomeScoreRowArtwork(activity: activity)
                                .frame(width: 40, height: 40)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(activity.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.appTextPrimary)
                                if let row = rows.first {
                                    Text("⭐\(row.stars) • \(row.accuracyPercent)% • combo \(row.bestCombo)")
                                        .font(.caption)
                                        .foregroundStyle(Color.appTextSecondary)
                                } else {
                                    Text("No runs recorded yet")
                                        .font(.caption)
                                        .foregroundStyle(Color.appTextSecondary)
                                }
                            }
                            Spacer()
                        }
                        .padding(10)
                        .appDepthCard(cornerRadius: 12)
                    }
                }

                Spacer(minLength: 60)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Home")
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
            }
        }
    }
}

// MARK: - Quick launch tile

private struct HomeActivityTile: View {
    let activity: ActivityId

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.appPrimary.opacity(0.18))

                HomeActivityMicroScene(activity: activity)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                Image(systemName: iconName)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.appPrimary)
                    .padding(4)
                    .background(.ultraThinMaterial, in: Circle())
                    .offset(x: 14, y: -14)
            }
            .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 2) {
                Text(activity.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Text(activity.subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.appTextSecondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            Image(systemName: "arrow.up.right.circle.fill")
                .foregroundStyle(Color.appAccent)
                .font(.title3)
        }
        .padding(10)
        .appDepthCard(cornerRadius: 12)
    }

    private var iconName: String {
        switch activity {
        case .symphonyTaps: return "music.note"
        case .symphonicSlide: return "waveform.path"
        case .harmonyCascade: return "metronome"
        }
    }
}

// MARK: - Hero + strip art

private struct HomeHeroIllustration: View {
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.appSurface.opacity(0.9), Color.appBackground.opacity(0.95)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Group {
                if progress.accessibilityReduceMotion {
                    HomeHeroCanvas(
                        time: 0,
                        highContrast: progress.accessibilityHighContrast,
                        reducedMotion: true
                    )
                } else {
                    TimelineView(.animation(minimumInterval: 1.0 / 24, paused: false)) { timeline in
                        HomeHeroCanvas(
                            time: timeline.date.timeIntervalSinceReferenceDate,
                            highContrast: progress.accessibilityHighContrast,
                            reducedMotion: false
                        )
                    }
                }
            }

            LinearGradient(
                colors: [
                    Color.appBackground.opacity(0.05),
                    Color.appBackground.opacity(0.72),
                    Color.appBackground.opacity(0.92)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Feel the pulse")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text("Tap, slide and hold to build perfect phrases.")
                        .font(.caption)
                        .foregroundStyle(Color.appTextSecondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "music.quarternote.3")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.appPrimary, Color.appAccent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: Color.appAccent.opacity(0.35), radius: 8, x: 0, y: 2)
            }
            .padding(14)
        }
    }
}

private struct HomeHeroCanvas: View {
    let time: TimeInterval
    let highContrast: Bool
    let reducedMotion: Bool

    var body: some View {
        Canvas { context, size in
            drawStaffRibbon(in: context, size: size)
            drawWaves(in: context, size: size)
            drawSparkles(in: context, size: size)
            drawPulseOrbs(in: context, size: size)
        }
        .allowsHitTesting(false)
    }

    private func drawStaffRibbon(in context: GraphicsContext, size: CGSize) {
        for i in 0 ..< 4 {
            let y = size.height * 0.42 + CGFloat(i) * 7
            var p = Path()
            p.move(to: CGPoint(x: 12, y: y))
            p.addQuadCurve(to: CGPoint(x: size.width - 12, y: y + 6), control: CGPoint(x: size.width * 0.52, y: y - 10))
            context.stroke(
                p,
                with: .color(Color.appAccent.opacity(highContrast ? 0.35 : 0.22)),
                lineWidth: 1
            )
        }
    }

    private func drawWaves(in context: GraphicsContext, size: CGSize) {
        let phases: [CGFloat] = [1.7, 2.35, -1.2]
        let widths: [CGFloat] = [1.5, 2, 2.25]
        let strengths: [CGFloat] = [0.5, 0.38, 0.55]
        for idx in phases.indices {
            var wavePath = Path()
            let baseY = size.height * 0.58 + CGFloat(idx) * 14
            wavePath.move(to: CGPoint(x: 0, y: baseY))
            for x in stride(from: CGFloat(0), through: size.width, by: 6) {
                let wobble = CGFloat(
                    sin(Double(x / 38) + Double(time) * Double(phases[idx]))
                )
                let y =
                    baseY + wobble * (9 - CGFloat(idx) * 2)
                wavePath.addLine(to: CGPoint(x: x, y: y))
            }
            let boost: CGFloat = highContrast ? 1.15 : 1
            let opacity = min(1, strengths[idx] * boost)
            context.stroke(
                wavePath,
                with: .color(Color.appAccent.opacity(opacity)),
                lineWidth: widths[idx]
            )
        }
    }

    private func drawSparkles(in context: GraphicsContext, size: CGSize) {
        let sparkleCount = reducedMotion ? 4 : 7
        for i in 0 ..< sparkleCount {
            let t = sparkleCount <= 1 ? 0 : CGFloat(i) / CGFloat(sparkleCount - 1)
            let drift = CGFloat(sin(time * 1.2 + Double(i) * 0.45)) * (reducedMotion ? 0 : 7)
            let cx = size.width * 0.06 + drift + t * size.width * 0.82
            let cy = max(
                24,
                min(
                    size.height * 0.18 + CGFloat(cos(time * 1.4 + Double(i) * 0.55)) * 22 + 32,
                    size.height * 0.4
                )
            )
            let r = CGFloat(2 + (i % 3))
            let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
            context.fill(
                Circle().path(in: rect),
                with: .color(Color.appPrimary.opacity(0.28 + 0.1 * Double(i % 3)))
            )
        }
    }

    private func drawPulseOrbs(in context: GraphicsContext, size: CGSize) {
        let count = reducedMotion ? 6 : 10
        for i in 0 ..< count {
            let divisor = CGFloat(max(count - 1, 1))
            let px = CGFloat(i) / divisor * max(size.width - 24, 1) + 12
            let py = size.height * 0.28 + CGFloat(sin(time * 1.9 + Double(i) * 0.55)) * 16
            let r: CGFloat = 3 + CGFloat(i % 3)
            let rect = CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)
            context.fill(
                Circle().path(in: rect),
                with: .color(Color.appPrimary.opacity(0.55 + 0.08 * CGFloat(i % 4)))
            )
        }
    }
}

private struct HomeWidgetsAccentStrip: View {
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.appSurface.opacity(0.75), Color.appBackground.opacity(0.55)],
                startPoint: .leading,
                endPoint: .trailing
            )

            Group {
                if progress.accessibilityReduceMotion {
                    HomeWidgetsStripCanvas(time: 0, highContrast: progress.accessibilityHighContrast)
                } else {
                    TimelineView(.animation(minimumInterval: 1.0 / 15, paused: false)) { timeline in
                        HomeWidgetsStripCanvas(
                            time: timeline.date.timeIntervalSinceReferenceDate,
                            highContrast: progress.accessibilityHighContrast
                        )
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct HomeWidgetsStripCanvas: View {
    let time: TimeInterval
    let highContrast: Bool

    var body: some View {
        Canvas { context, size in
            let barCount = 18
            for i in 0 ..< barCount {
                let t = Double(i) / Double(barCount - 1)
                let x = CGFloat(t) * (size.width - 16) + 8
                let h = max(6, (sin(time * 2.1 + Double(i) * 0.45) * 0.5 + 0.5) * Double(size.height * 0.72))
                let w: CGFloat = (size.width - 24) / CGFloat(barCount) - 2
                let rect = CGRect(x: x - w / 2, y: size.height - CGFloat(h) - 6, width: w, height: CGFloat(h))
                let opacity = highContrast ? 0.55 : 0.42
                context.fill(
                    RoundedRectangle(cornerRadius: 3, style: .continuous).path(in: rect),
                    with: .color(i % 3 == 0 ? Color.appPrimary.opacity(opacity + 0.12) : Color.appAccent.opacity(opacity))
                )
            }
        }
    }
}

// MARK: - Activity micro-scenes

private struct HomeActivityMicroScene: View {
    let activity: ActivityId
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.appBackground.opacity(0.45), Color.appSurface.opacity(0.35)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Group {
                if progress.accessibilityReduceMotion {
                    HomeActivityMicroCanvas(activity: activity, time: 0)
                } else {
                    TimelineView(.animation(minimumInterval: 1.0 / 20, paused: false)) { timeline in
                        HomeActivityMicroCanvas(
                            activity: activity,
                            time: timeline.date.timeIntervalSinceReferenceDate
                        )
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct HomeActivityMicroCanvas: View {
    let activity: ActivityId
    let time: TimeInterval

    var body: some View {
        Canvas { context, size in
            switch activity {
            case .symphonyTaps:
                drawTaps(in: context, size: size)
            case .symphonicSlide:
                drawSlide(in: context, size: size)
            case .harmonyCascade:
                drawCascade(in: context, size: size)
            }
        }
    }

    private func drawTaps(in context: GraphicsContext, size: CGSize) {
        for i in 0 ..< 3 {
            let y = size.height * 0.22 + CGFloat(i) * 9
            var line = Path()
            line.move(to: CGPoint(x: 6, y: y))
            line.addLine(to: CGPoint(x: size.width - 6, y: y))
            context.stroke(line, with: .color(.appAccent.opacity(0.35)), lineWidth: 1)
        }
        let zoneY = size.height * 0.56
        var zone = Path()
        zone.move(to: CGPoint(x: 6, y: zoneY))
        zone.addLine(to: CGPoint(x: size.width - 6, y: zoneY))
        context.stroke(zone, with: .color(.appPrimary.opacity(0.75)), lineWidth: 2)

        for track in 0 ..< 3 {
            let x = [0.22, 0.52, 0.78][track] * size.width
            let speed: CGFloat = 52
            let phase = CGFloat(track) * ((size.height + 16) / 3)
            let raw = CGFloat(time) * speed + phase
            let y = raw.truncatingRemainder(dividingBy: size.height + 16) - 8
            let note = CGRect(x: x - 5, y: y, width: 10, height: 10)
            context.fill(Circle().path(in: note), with: .color(.appPrimary.opacity(0.9)))
        }
    }

    private func drawSlide(in context: GraphicsContext, size: CGSize) {
        var path = Path()
        path.move(to: CGPoint(x: size.width * 0.1, y: size.height * 0.82))
        path.addQuadCurve(
            to: CGPoint(x: size.width * 0.9, y: size.height * 0.82),
            control: CGPoint(x: size.width * 0.5, y: size.height * 0.08)
        )
        context.stroke(path, with: .color(.appAccent.opacity(0.55)), style: StrokeStyle(lineWidth: 2, lineCap: .round))

        let u = (CGFloat(time) * 0.22).truncatingRemainder(dividingBy: 1)
        let bx = quadraticPoint(t: u, p0: CGPoint(x: size.width * 0.1, y: size.height * 0.82), p1: CGPoint(x: size.width * 0.5, y: size.height * 0.08), p2: CGPoint(x: size.width * 0.9, y: size.height * 0.82))
        let note = CGRect(x: bx.x - 7, y: bx.y - 7, width: 14, height: 14)
        context.fill(Circle().path(in: note), with: .color(.appPrimary.opacity(0.95)))
        context.stroke(Circle().path(in: note), with: .color(.appAccent.opacity(0.5)), lineWidth: 2)
    }

    private func drawCascade(in context: GraphicsContext, size: CGSize) {
        let baseY = size.height - 14
        var timeline = Path()
        timeline.move(to: CGPoint(x: 8, y: baseY))
        timeline.addLine(to: CGPoint(x: size.width - 8, y: baseY))
        context.stroke(timeline, with: .color(.appAccent.opacity(0.65)), lineWidth: 4)

        let x = size.width * 0.52
        let travel = CGFloat(time.truncatingRemainder(dividingBy: 4) / 4) * (size.height * 0.62)
        let ny = baseY - 12 - travel
        let head = CGRect(x: x - 8, y: ny - 8, width: 16, height: 16)
        context.fill(RoundedRectangle(cornerRadius: 6, style: .continuous).path(in: head), with: .color(.appPrimary.opacity(0.95)))

        let holdW: CGFloat = 18
        let holdH: CGFloat = max(8, 10 + sin(time * 4) * 3)
        let hold = CGRect(x: x - holdW / 2, y: ny + 10, width: holdW, height: holdH)
        context.fill(
            RoundedRectangle(cornerRadius: 4, style: .continuous).path(in: hold),
            with: .color(.appAccent.opacity(0.35))
        )
    }

    private func quadraticPoint(t: CGFloat, p0: CGPoint, p1: CGPoint, p2: CGPoint) -> CGPoint {
        let u = 1 - t
        let tt = t * t
        let uu = u * u
        let x = uu * p0.x + 2 * u * t * p1.x + tt * p2.x
        let y = uu * p0.y + 2 * u * t * p1.y + tt * p2.y
        return CGPoint(x: x, y: y)
    }
}

// MARK: - Leaderboard row art

private struct HomeScoreRowArtwork: View {
    let activity: ActivityId
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.appPrimary.opacity(0.12))

            Group {
                if progress.accessibilityReduceMotion {
                    HomeActivityMicroCanvas(activity: activity, time: 0)
                } else {
                    TimelineView(.animation(minimumInterval: 1.0 / 12, paused: false)) { timeline in
                        HomeActivityMicroCanvas(activity: activity, time: timeline.date.timeIntervalSinceReferenceDate)
                    }
                }
            }
            .scaleEffect(0.72)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .allowsHitTesting(false)
    }
}
