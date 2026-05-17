import SwiftUI
import UIKit

struct GameResultView: View {
    @EnvironmentObject private var progress: ProgressStore
    let success: Bool
    let stars: Int
    let metricTitle: String
    let metricValue: String
    let showNextLevel: Bool
    let achievementTitles: [String]
    var analytics: PostLevelAnalytics? = nil
    var goalTitle: String? = nil
    var goalCompleted: Bool = false
    var isPractice: Bool = false
    let onNextLevel: () -> Void
    let onRetry: () -> Void
    let onBackToLevels: () -> Void

    @State private var starReveal = 0
    @State private var bannerOffset: CGFloat = -280

    var body: some View {
        ZStack {
            AppChromeBackground().ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    Text(success ? "Well Played" : "Keep Going")
                        .font(.largeTitle.bold())
                        .foregroundStyle(Color.appTextPrimary)

                    if isPractice {
                        Text("Practice Mode")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.appAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.appSurface.opacity(0.8)))
                    }

                    if success {
                        HStack(spacing: 10) {
                            ForEach(0 ..< 3, id: \.self) { i in
                                Image(systemName: i < stars ? "star.fill" : "star")
                                    .font(.system(size: 44))
                                    .foregroundStyle(i < stars ? Color.appAccent : Color.appTextSecondary.opacity(0.5))
                                    .shadow(color: i < stars ? Color.appAccent.opacity(0.55) : .clear, radius: i < stars ? 10 : 0)
                                    .scaleEffect(i < starReveal ? 1 : 0.4)
                                    .opacity(i < starReveal ? 1 : 0)
                            }
                        }
                        .padding(.vertical, 8)

                        VStack(spacing: 6) {
                            Text(metricTitle)
                                .font(.subheadline)
                                .foregroundStyle(Color.appTextSecondary)
                            Text(metricValue)
                                .font(.system(size: 42, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.appPrimary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .appDepthCard(cornerRadius: 18, emphasis: true)

                    } else {
                        HStack(spacing: 10) {
                            ForEach(0 ..< 3, id: \.self) { _ in
                                Image(systemName: "star")
                                    .font(.system(size: 44))
                                    .foregroundStyle(Color.appTextSecondary.opacity(0.5))
                            }
                        }
                        .padding(.vertical, 8)

                        Text("Try refining timing and stay aligned with the pulse.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Color.appTextSecondary)
                            .padding(.horizontal)

                        Button {
                            HapticKit.buttonTap()
                            onRetry()
                        } label: {
                            Text("Try Again")
                                .frame(maxWidth: .infinity)
                                .appProminentButton()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }

                    if !achievementTitles.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("New recognition")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.appTextSecondary)
                            ForEach(achievementTitles, id: \.self) { t in
                                Text(t)
                                    .font(.headline)
                                    .foregroundStyle(Color.appTextPrimary)
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .appDepthCard(cornerRadius: 16, emphasis: true)
                        .offset(y: bannerOffset)
                    }

                    if let goalTitle {
                        AppSectionCard(title: "Session Goal", subtitle: "Target for this run.") {
                            HStack {
                                AppTag(text: goalTitle, isActive: true)
                                Spacer()
                                Text(goalCompleted ? "Completed" : "Not completed")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(goalCompleted ? Color.appAccent : Color.appTextSecondary)
                            }
                        }
                    }

                    if let analytics {
                        AppSectionCard(title: "Post-Level Analytics", subtitle: "Breakdown of this attempt.") {
                            HStack {
                                DashboardMetricCell(title: "Early", value: "\(analytics.earlyTaps)", icon: "arrow.up.left")
                                DashboardMetricCell(title: "Late", value: "\(analytics.lateTaps)", icon: "arrow.down.right")
                            }
                            HStack {
                                DashboardMetricCell(title: "Left Miss", value: "\(analytics.missLeftZone)", icon: "arrow.left")
                                DashboardMetricCell(title: "Right Miss", value: "\(analytics.missRightZone)", icon: "arrow.right")
                            }
                            HStack {
                                Text("Hardest: \(analytics.hardestSegment)")
                                Spacer()
                                Text("Best combo \(analytics.bestCombo)")
                            }
                            .font(.caption)
                            .foregroundStyle(Color.appTextSecondary)
                        }
                    }

                    if success {
                        VStack(spacing: 12) {
                            if showNextLevel {
                                Button {
                                    HapticKit.buttonTap()
                                    onNextLevel()
                                } label: {
                                    Text("Next Level")
                                        .frame(maxWidth: .infinity)
                                        .appProminentButton()
                                }
                                .buttonStyle(PrimaryButtonStyle())
                            }
                            Button {
                                HapticKit.buttonTap()
                                onRetry()
                            } label: {
                                Text("Retry")
                                    .frame(maxWidth: .infinity)
                                    .appSecondaryButton()
                            }
                            .buttonStyle(PrimaryButtonStyle())
                        }
                    }

                    Button {
                        HapticKit.buttonTap()
                        onBackToLevels()
                    } label: {
                        Text("Back to Levels")
                            .frame(maxWidth: .infinity)
                            .appSecondaryButton()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 12)
            }
        }
        .onAppear {
            if success {
                GameSounds.success()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                for i in 0 ..< min(stars, 3) {
                    let delay = Double(i) * 0.15
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                        if progress.accessibilityReduceMotion {
                            starReveal = i + 1
                        } else {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                                starReveal = i + 1
                            }
                        }
                        HapticKit.starEarned()
                    }
                }
                if stars == 0 {
                    starReveal = 0
                }
            } else {
                GameSounds.fail()
            }

            if !achievementTitles.isEmpty {
                if progress.accessibilityReduceMotion {
                    bannerOffset = 0
                } else {
                    withAnimation(.easeInOut(duration: 2.0)) {
                        bannerOffset = 0
                    }
                }
            }
        }
    }
}

enum AchievementChange {
    static func newTitles(before: ProgressStore.AchievementSnapshot, store: ProgressStore) -> [String] {
        let a = store.achievementSnapshot()
        var titles: [String] = []
        if a.firstStar && !before.firstStar { titles.append("First Star") }
        if a.melodyMaster && !before.melodyMaster { titles.append("Melody Master") }
        if a.timeWellSpent && !before.timeWellSpent { titles.append("Time Well Spent") }
        if a.rhythmStreak && !before.rhythmStreak { titles.append("Rhythm Streak") }
        if a.allLevels && !before.allLevels { titles.append("All Levels Unlocked") }
        if a.topPerformance && !before.topPerformance { titles.append("Top Performance") }
        if a.guidedJourney && !before.guidedJourney { titles.append("Guided Journey") }
        if a.starCollector && !before.starCollector { titles.append("Star Collector") }
        return titles
    }
}
