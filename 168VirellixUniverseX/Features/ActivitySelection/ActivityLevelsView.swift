import SwiftUI

struct ActivityLevelsView: View {
    let activity: ActivityId
    @EnvironmentObject private var progress: ProgressStore
    @State private var difficulty: Difficulty = .easy
    @State private var route: ActivityRoute?
    @State private var practiceMode = false
    @State private var adaptiveDifficulty = false
    @State private var ghostReplayEnabled = true
    @State private var goal: SessionGoal = .accuracy

    private let levels = Array(0 ..< 5)

    var body: some View {
        ScrollableContainer {
            VStack(alignment: .leading, spacing: 18) {
                Text(activity.title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.appTextPrimary)
                Text(activity.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextSecondary)

                Picker("Difficulty", selection: $difficulty) {
                    ForEach(Difficulty.allCases) { d in
                        Text(d.title).tag(d)
                    }
                }
                .pickerStyle(.segmented)

                AppSectionCard(title: "Session Setup", subtitle: "Configure this run before level start.") {
                    Toggle("Practice Mode", isOn: $practiceMode)
                        .foregroundStyle(Color.appTextSecondary)
                    Toggle("Adaptive Difficulty", isOn: $adaptiveDifficulty)
                        .foregroundStyle(Color.appTextSecondary)
                    Toggle("Ghost Replay", isOn: $ghostReplayEnabled)
                        .foregroundStyle(Color.appTextSecondary)
                    Picker("Goal", selection: $goal) {
                        ForEach(SessionGoal.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(levels, id: \.self) { level in
                        let unlocked = progress.isLevelUnlocked(activity: activity, difficulty: difficulty, levelIndex: level)
                        let stars = progress.stars(for: activity, difficulty: difficulty, levelIndex: level)
                        Button {
                            if unlocked {
                                HapticKit.majorAction()
                                let options = SessionOptions(
                                    practiceMode: practiceMode,
                                    adaptiveDifficulty: adaptiveDifficulty,
                                    ghostReplayEnabled: ghostReplayEnabled,
                                    goal: goal
                                )
                                progress.setSessionOptions(options)
                                route = ActivityRoute(activity: activity, difficulty: difficulty, levelIndex: level, session: options)
                            } else {
                                HapticKit.error()
                            }
                        } label: {
                            levelLabel(level: level, unlocked: unlocked, stars: stars)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                }
            }
            .padding(.bottom, 12)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $route) { r in
            destination(for: r)
        }
        .onAppear {
            practiceMode = progress.sessionOptions.practiceMode
            adaptiveDifficulty = progress.sessionOptions.adaptiveDifficulty
            ghostReplayEnabled = progress.sessionOptions.ghostReplayEnabled
            goal = progress.sessionOptions.goal
        }
    }

    @ViewBuilder
    private func destination(for r: ActivityRoute) -> some View {
        switch r.activity {
        case .symphonyTaps:
            SymphonyTapsView(difficulty: r.difficulty, levelIndex: r.levelIndex, session: r.session)
        case .symphonicSlide:
            SymphonicSlideView(difficulty: r.difficulty, levelIndex: r.levelIndex, session: r.session)
        case .harmonyCascade:
            HarmonyCascadeView(difficulty: r.difficulty, levelIndex: r.levelIndex, session: r.session)
        }
    }

    @ViewBuilder
    private func levelLabel(level: Int, unlocked: Bool, stars: Int) -> some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: unlocked
                                ? [Color.appSurface.opacity(0.95), Color.appBackground.opacity(0.7)]
                                : [Color.appBackground.opacity(0.5), Color.appSurface.opacity(0.4)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                if unlocked {
                    VStack(spacing: 4) {
                        Text("Level \(level + 1)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color.appTextPrimary)
                        AppTag(text: stars == 3 ? "Perfect" : "Best \(stars)⭐", isActive: stars > 0)
                    }
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(Color.appTextSecondary)
                        Text("Locked")
                            .font(.caption2)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                }
            }
            .frame(minHeight: 72)

            HStack(spacing: 4) {
                ForEach(0 ..< 3, id: \.self) { i in
                    Image(systemName: i < stars ? "star.fill" : "star")
                        .font(.caption)
                        .foregroundStyle(i < stars ? Color.appAccent : Color.appTextSecondary.opacity(0.55))
                }
            }
        }
        .padding(8)
        .appDepthCard(cornerRadius: 16, emphasis: unlocked)
    }
}

struct ActivityRoute: Hashable, Identifiable {
    let activity: ActivityId
    let difficulty: Difficulty
    let levelIndex: Int
    let session: SessionOptions

    var id: String { "\(activity.rawValue)-\(difficulty.rawValue)-\(levelIndex)" }
}
