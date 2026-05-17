import SwiftUI

struct SymphonyTapsView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss

    let difficulty: Difficulty
    let session: SessionOptions

    @StateObject private var model: SymphonyTapsViewModel
    @State private var showResult = false
    @State private var hasRecorded = false
    @State private var achievementTitles: [String] = []
    @State private var resultStars = 0
    @State private var resultSuccess = false

    init(difficulty: Difficulty, levelIndex: Int, session: SessionOptions) {
        self.difficulty = difficulty
        self.session = session
        _model = StateObject(wrappedValue: SymphonyTapsViewModel(difficulty: difficulty, levelIndex: levelIndex))
    }

    var body: some View {
        ZStack {
            AppChromeBackground().ignoresSafeArea()

            GeometryReader { geo in
                let w = geo.size.width
                let h = max(380, geo.size.height * 0.68)
                let laneW = w / 4
                let noteSize: CGFloat = progress.accessibilityLargeTargets ? 42 : 30

                VStack(spacing: 6) {
                    ZStack(alignment: .top) {
                        staffCanvas(width: w, height: h)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onEnded { value in
                                        model.handleTap(at: value.location, laneWidth: laneW, originX: 0)
                                    }
                            )

                        ForEach(model.noteSchedule.filter { model.sceneElapsed >= $0.spawnTime && !$0.isHit }) { note in
                            let y = model.yPosition(spawnTime: note.spawnTime, elapsed: model.sceneElapsed)
                            Circle()
                                .fill(Color.appPrimary)
                            .frame(width: noteSize, height: noteSize)
                                .overlay(
                                    Rectangle()
                                        .fill(Color.appAccent)
                                        .frame(width: 3, height: 24)
                                        .offset(x: 9, y: -16)
                                )
                                .position(x: laneW * (CGFloat(note.lane) + 0.5), y: y)
                                .allowsHitTesting(false)
                        }

                    if session.ghostReplayEnabled {
                        ForEach(Array(model.ghostPoints.enumerated()), id: \.offset) { _, point in
                            Circle()
                                .stroke(Color.appAccent.opacity(0.65), lineWidth: 1.5)
                                .frame(width: 20, height: 20)
                                .position(point)
                                .allowsHitTesting(false)
                        }
                    }

                        targetBand(height: h, width: w)

                        VStack {
                        HStack {
                            Text("Combo \(model.currentCombo)x")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.appAccent)
                            Spacer()
                            Text("Best \(model.bestCombo)")
                                .font(.caption)
                                .foregroundStyle(Color.appTextSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 8)
                            Spacer(minLength: 0)
                            statusBar
                        }
                    }
                    .frame(width: w, height: h, alignment: .top)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 4)
                .onAppear {
                    model.configure(with: session, tapTolerance: progress.calibrationTapTolerance)
                    model.playSurfaceHeight = h
                    model.start()
                    hasRecorded = false
                }
                .onDisappear {
                    model.stopTimers()
                }
                .onChange(of: model.phase) { newValue in
                    if newValue == .won || newValue == .lost {
                        presentResultIfNeeded()
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Symphony Taps")
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
            }
        }
        .redFlash(trigger: model.flashTrigger)
        .fullScreenCover(isPresented: $showResult) {
            GameResultView(
                success: resultSuccess,
                stars: resultStars,
                metricTitle: "Accuracy",
                metricValue: "\(Int((resultSuccess ? model.accuracy : 0) * 100))%",
                showNextLevel: resultSuccess && model.levelIndex < 4,
                achievementTitles: achievementTitles,
                analytics: model.analytics,
                goalTitle: session.goal.title,
                goalCompleted: model.goalCompleted,
                isPractice: session.practiceMode,
                onNextLevel: {
                    showResult = false
                    hasRecorded = false
                    model.goToNextLevel()
                },
                onRetry: {
                    showResult = false
                    hasRecorded = false
                    model.restart()
                },
                onBackToLevels: {
                    showResult = false
                    dismiss()
                }
            )
            .environmentObject(progress)
        }
    }

    private var statusBar: some View {
        HStack {
            Text("Timing")
                .foregroundStyle(Color.appTextSecondary)
            Spacer()
            if model.phase == .playing {
                Text("Stay precise near the band.")
                    .font(.caption)
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
    }

    private func staffCanvas(width: CGFloat, height: CGFloat) -> some View {
        Canvas { context, size in
            for i in 0 ..< 5 {
                let y = CGFloat(i) / 4.0 * (size.height * 0.85) + size.height * 0.075
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(path, with: .color(.appAccent.opacity(0.45)), lineWidth: 1.5)
            }
        }
        .frame(width: width, height: height)
    }

    private func targetBand(height: CGFloat, width: CGFloat) -> some View {
        let y = model.targetY
        return RoundedRectangle(cornerRadius: 10)
            .stroke(Color.appAccent.opacity(0.85), lineWidth: 2)
            .frame(width: width * 0.9, height: 44)
            .position(x: width / 2, y: y)
            .allowsHitTesting(false)
    }

    private func presentResultIfNeeded() {
        guard hasRecorded == false else { return }
        hasRecorded = true

        let before = progress.achievementSnapshot()
        let won = model.phase == .won
        let stars = won ? StarTier.from(accuracy: model.accuracy) : 0

        if !session.practiceMode {
            progress.recordSessionCompleted(
                activity: .symphonyTaps,
                difficulty: difficulty,
                levelIndex: model.levelIndex,
                starsEarned: stars,
                playSeconds: model.playTimeSeconds(),
                won: won
            )
            progress.recordLeaderboard(
                activity: .symphonyTaps,
                difficulty: difficulty,
                stars: stars,
                accuracy: model.accuracy,
                bestCombo: model.bestCombo
            )
        }

        achievementTitles = AchievementChange.newTitles(before: before, store: progress)
        resultSuccess = won
        resultStars = stars
        showResult = true
    }
}
