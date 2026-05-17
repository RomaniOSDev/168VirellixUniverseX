import SwiftUI

private struct AchievementDefinition: Identifiable {
    let id: Int
    let title: String
    let subtitle: String
    let isUnlocked: (ProgressStore) -> Bool

    static let all: [AchievementDefinition] = [
        AchievementDefinition(id: 0, title: "First Star", subtitle: "Earned your first STAR ⭐ by completing a melody.") { $0.totalStarsEarned >= 1 },
        AchievementDefinition(id: 1, title: "Melody Master", subtitle: "Played over ten musical activities.") { $0.totalActivitiesPlayed >= 10 },
        AchievementDefinition(id: 2, title: "Time Well Spent", subtitle: "Spent an hour perfecting your tunes.") { $0.totalPlayTimeSeconds >= 3600 },
        AchievementDefinition(id: 3, title: "Rhythm Streak", subtitle: "Maintained a play streak over three days.") { $0.streakCount >= 3 },
        AchievementDefinition(id: 4, title: "All Levels Unlocked", subtitle: "Accessed all available musical levels.") { $0.allLevelsUnlockedFlag },
        AchievementDefinition(id: 5, title: "Top Performance", subtitle: "Achieved maximum stars in one activity.") { $0.hasEarnedThreeStarsOnAnyLevel },
        AchievementDefinition(id: 6, title: "Guided Journey", subtitle: "Completed onboarding tutorials.") { $0.hasSeenOnboarding },
        AchievementDefinition(id: 7, title: "Star Collector", subtitle: "Earned 25 stars total.") { $0.totalStarsEarned >= 25 }
    ]
}

struct AchievementsView: View {
    @EnvironmentObject private var progress: ProgressStore
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
    private var unlockedCount: Int {
        AchievementDefinition.all.filter { $0.isUnlocked(progress) }.count
    }

    var body: some View {
        ScrollableContainer {
            VStack(spacing: 12) {
                AppSectionCard(
                    title: "Progress Overview",
                    subtitle: "Track your milestone completion."
                ) {
                    ChallengeProgressCell(
                        title: "Achievements",
                        detail: "Unlocked \(unlockedCount) of \(AchievementDefinition.all.count)",
                        progress: Double(unlockedCount) / Double(AchievementDefinition.all.count),
                        trailing: "\(unlockedCount)/\(AchievementDefinition.all.count)"
                    )
                }

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(AchievementDefinition.all) { item in
                        AchievementBadge(
                            title: item.title,
                            subtitle: item.subtitle,
                            unlocked: item.isUnlocked(progress)
                        )
                    }
                }
            }
            .padding(.bottom, 64)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Achievements")
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
            }
        }
    }
}

private struct AchievementBadge: View {
    let title: String
    let subtitle: String
    let unlocked: Bool

    @State private var pulse = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: unlocked
                                ? [Color.appPrimary.opacity(0.42), Color.appSurface.opacity(0.85)]
                                : [Color.appSurface.opacity(0.86), Color.appBackground.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                VStack(spacing: 6) {
                    Image(systemName: unlocked ? "star.circle.fill" : "lock.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(unlocked ? Color.appAccent : Color.appTextSecondary)
                        .scaleEffect(unlocked && pulse ? 1.06 : 1)
                        .shadow(color: unlocked ? Color.appAccent.opacity(pulse ? 0.6 : 0.15) : .clear, radius: unlocked ? 12 : 0)
                    Text(unlocked ? "Unlocked" : "Locked")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(unlocked ? Color.appAccent : Color.appTextSecondary)
                }
            }
            .frame(height: 92)

            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.appTextPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .appDepthCard(cornerRadius: 18, emphasis: unlocked)
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(unlocked ? Color.appAccent.opacity(0.55) : Color.clear, lineWidth: 1.5)
        }
        .onChange(of: unlocked) { newValue in
            if newValue {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                    pulse = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                        pulse = false
                    }
                }
            }
        }
    }
}
