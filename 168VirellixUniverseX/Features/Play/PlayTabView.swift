import SwiftUI

struct PlayTabView: View {
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        ScrollableContainer {
            VStack(alignment: .leading, spacing: 16) {
                AppSectionCard(
                    title: "Rhythm Session",
                    subtitle: "Compose symphonic runs with rhythm and focus."
                ) {
                    HStack(spacing: 10) {
                        DashboardMetricCell(
                            title: "Stars",
                            value: "\(progress.totalStarsEarned)",
                            icon: "star.fill"
                        )
                        DashboardMetricCell(
                            title: "Played",
                            value: "\(progress.totalActivitiesPlayed)",
                            icon: "waveform.path.ecg"
                        )
                    }
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.appSurface.opacity(0.85), Color.appBackground.opacity(0.55)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    PlayAnimatedBackdrop()
                }
                .frame(height: 140)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.appAccent.opacity(0.2), lineWidth: 1)
                )
                .shadow(color: Color.appBackground.opacity(0.18), radius: 7, x: 0, y: 4)

                AppSectionCard(
                    title: "Daily Challenges",
                    subtitle: "Complete tasks and claim extra STARS."
                ) {
                    ForEach(progress.dailyChallenges.prefix(3)) { item in
                        VStack(spacing: 8) {
                            ChallengeProgressCell(
                                title: item.title,
                                detail: item.description,
                                progress: min(1.0, Double(item.progress) / Double(max(1, item.target))),
                                trailing: "\(item.progress)/\(item.target)"
                            )
                            if item.claimed {
                                Text("Claimed")
                                    .font(.caption2)
                                    .foregroundStyle(Color.appTextSecondary)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                            } else if item.isComplete {
                                Button("Claim") {
                                    HapticKit.buttonTap()
                                    let reward = progress.claimChallenge(id: item.id)
                                    if reward > 0 { HapticKit.starEarned() }
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.appPrimary)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                            }
                        }
                    }
                }

                VStack(spacing: 14) {
                    ForEach(ActivityId.allCases) { activity in
                        NavigationLink {
                            ActivityLevelsView(activity: activity)
                        } label: {
                            ActivityCard(activity: activity, title: activity.title, subtitle: activity.subtitle, icon: icon(for: activity))
                        }
                        .buttonStyle(ActivityCardButtonStyle())
                    }
                }
                .padding(.bottom, 64)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Play")
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
            }
        }
    }

    private func icon(for activity: ActivityId) -> String {
        switch activity {
        case .symphonyTaps: return "music.note"
        case .symphonicSlide: return "waveform.path"
        case .harmonyCascade: return "metronome"
        }
    }
}

private struct PlayAnimatedBackdrop: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for i in 0 ..< 18 {
                    let x = CGFloat(i) / 17 * size.width
                    let y = size.height * 0.55 + sin(t * 1.5 + CGFloat(i) * 0.35) * 16
                    let r = CGRect(x: x - 3, y: y - 3, width: 6, height: 6)
                    let circle = Circle().path(in: r)
                    context.fill(circle, with: .color(.appAccent.opacity(Double(0.15 + 0.12 * sin(CGFloat(i) + CGFloat(t))))))
                }
            }
        }
    }
}

private struct ActivityCard: View {
    @EnvironmentObject private var progress: ProgressStore
    let activity: ActivityId
    let title: String
    let subtitle: String
    let icon: String

    private var starsSummary: String {
        var sum = 0
        for d in Difficulty.allCases {
            for level in 0 ..< 5 {
                sum += progress.stars(for: activity, difficulty: d, levelIndex: level)
            }
        }
        return "\(sum)⭐"
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.appPrimary.opacity(0.35))
                Image(systemName: icon)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Color.appPrimary)
            }
            .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextSecondary)
                HStack(spacing: 6) {
                    AppTag(text: starsSummary, isActive: true)
                    AppTag(text: "5 Levels", isActive: false)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .foregroundStyle(Color.appAccent)
        }
        .padding(16)
        .appDepthCard(cornerRadius: 18, emphasis: true)
    }
}

private struct ActivityCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: configuration.isPressed)
    }
}
