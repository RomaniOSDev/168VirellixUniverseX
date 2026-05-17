import SwiftUI

struct HarmonyCascadeView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss

    let difficulty: Difficulty
    let session: SessionOptions

    @StateObject private var model: HarmonyCascadeViewModel
    @State private var showResult = false
    @State private var hasRecorded = false
    @State private var achievementTitles: [String] = []
    @State private var resultStars = 0
    @State private var resultSuccess = false

    init(difficulty: Difficulty, levelIndex: Int, session: SessionOptions) {
        self.difficulty = difficulty
        self.session = session
        _model = StateObject(wrappedValue: HarmonyCascadeViewModel(difficulty: difficulty, levelIndex: levelIndex))
    }

    var body: some View {
        ZStack {
            AppChromeBackground().ignoresSafeArea()

            GeometryReader { geo in
                let safeWidth = sanitizedDimension(geo.size.width, fallback: 390)
                let safeHeight = sanitizedDimension(geo.size.height, fallback: 844)
                let w = clampNonNegative(safeWidth - 32)
                let h = max(320, min(safeHeight * 0.74, safeHeight))
                let noteSize: CGFloat = progress.accessibilityLargeTargets ? 44 : 34

                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.appAccent.opacity(0.35), lineWidth: 1)
                        .frame(width: w, height: h)

                    Rectangle()
                        .fill(Color.appPrimary.opacity(0.2))
                        .frame(width: min(w * 0.92, w), height: 46)
                        .position(sanitizedBandPosition(boardWidth: w, boardHeight: h, captureY: model.captureY))

                    ForEach(model.notes.filter { !$0.settled }) { note in
                        VStack(spacing: 4) {
                            Text(String(format: "%.1fs", note.targetHold))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Color.appTextPrimary)
                            Circle()
                                .fill(Color.appPrimary)
                                .frame(width: noteSize, height: noteSize)
                        }
                        .position(sanitizedXY(note.centerX, note.y, inWidth: w, inHeight: h))
                    }

                    if session.ghostReplayEnabled {
                        ForEach(Array(model.ghostPoints.enumerated()), id: \.offset) { _, point in
                            Circle()
                                .stroke(Color.appAccent.opacity(0.62), lineWidth: 1)
                                .frame(width: 20, height: 20)
                                .position(sanitizedXY(point.x, point.y, inWidth: w, inHeight: h))
                                .allowsHitTesting(false)
                        }
                    }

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
                        .padding(.horizontal, 10)
                        .padding(.top, 8)
                        Spacer(minLength: 0)
                        Text("Press on the note as it crosses the band, then lift when the hold length matches.")
                            .font(.caption)
                            .foregroundStyle(Color.appTextSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                    }
                    .frame(width: w, height: h)
                }
                .frame(width: w, height: h, alignment: .topLeading)
                .contentShape(Rectangle())
                .highPriorityGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            model.touchBegan(at: value.location)
                        }
                        .onEnded { _ in
                            model.touchEnded()
                        }
                )
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 4)
                .onAppear {
                    model.configure(with: session, timingTolerance: progress.calibrationTimingTolerance)
                    model.boardWidth = w
                    model.boardHeight = h
                    model.start()
                    hasRecorded = false
                }
                .onDisappear {
                    model.stopTimers()
                }
                .onChange(of: model.phase) { newValue in
                    if newValue == .won || newValue == .lost {
                        presentResult()
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Harmony Cascade")
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
            }
        }
        .redFlash(trigger: model.flashTrigger)
        .fullScreenCover(isPresented: $showResult) {
            GameResultView(
                success: resultSuccess,
                stars: resultStars,
                metricTitle: "Timing",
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

    private func presentResult() {
        guard !hasRecorded else { return }
        hasRecorded = true
        let before = progress.achievementSnapshot()
        let won = model.phase == .won
        let stars = won ? StarTier.from(accuracy: model.accuracy) : 0
        if !session.practiceMode {
            progress.recordSessionCompleted(
                activity: .harmonyCascade,
                difficulty: difficulty,
                levelIndex: model.levelIndex,
                starsEarned: stars,
                playSeconds: model.playTimeSeconds(),
                won: won
            )
            progress.recordLeaderboard(
                activity: .harmonyCascade,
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

// MARK: - Layout safety (SwiftUI rejects non-finite / negative frame dimensions)

private func sanitizedDimension(_ value: CGFloat, fallback: CGFloat) -> CGFloat {
    guard value.isFinite, value >= 1 else {
        guard fallback.isFinite, fallback >= 1 else { return 390 }
        return fallback
    }
    return min(value, 8192)
}

private func clampNonNegative(_ value: CGFloat, minimum: CGFloat = 1) -> CGFloat {
    guard value.isFinite else { return minimum }
    return max(minimum, value)
}

private func sanitizedXY(_ x: CGFloat, _ y: CGFloat, inWidth width: CGFloat, inHeight height: CGFloat) -> CGPoint {
    let safeW = max(1, width)
    let safeH = max(1, height)
    let fx = x.isFinite ? x : safeW / 2
    let fy = y.isFinite ? y : safeH / 2
    return CGPoint(
        x: min(max(fx, 0), safeW),
        y: min(max(fy, 0), safeH)
    )
}

private func sanitizedBandPosition(boardWidth width: CGFloat, boardHeight height: CGFloat, captureY: CGFloat) -> CGPoint {
    let safeW = max(1, width)
    let safeH = max(1, height)
    let y = captureY.isFinite ? captureY : safeH * 0.82
    let clampedY = min(max(y, 0), safeH)
    return CGPoint(x: safeW / 2, y: clampedY)
}
