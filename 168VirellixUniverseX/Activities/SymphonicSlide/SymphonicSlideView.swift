import SwiftUI

struct SymphonicSlideView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss

    let difficulty: Difficulty
    let session: SessionOptions

    @StateObject private var model: SymphonicSlideViewModel
    @State private var showResult = false
    @State private var hasRecorded = false
    @State private var achievementTitles: [String] = []
    @State private var resultStars = 0
    @State private var resultSuccess = false

    init(difficulty: Difficulty, levelIndex: Int, session: SessionOptions) {
        self.difficulty = difficulty
        self.session = session
        _model = StateObject(wrappedValue: SymphonicSlideViewModel(difficulty: difficulty, levelIndex: levelIndex))
    }

    var body: some View {
        ZStack {
            AppChromeBackground().ignoresSafeArea()

            GeometryReader { geo in
                let w = geo.size.width - 32
                let h = max(400, geo.size.height * 0.72)
                let noteSize: CGFloat = progress.accessibilityLargeTargets ? 42 : 32

                ZStack(alignment: .topLeading) {
                    slidePaths(width: w, height: h)

                    ForEach(model.notes.filter { !$0.captured }) { note in
                        let x = note.originX + note.dragOffset
                        let gesture = DragGesture(minimumDistance: 0)
                            .onChanged { g in
                                model.setDrag(noteID: note.id, translationWidth: g.translation.width)
                            }

                        ZStack {
                            Circle()
                                .fill(Color.appPrimary)
                                .frame(width: noteSize, height: noteSize)
                            Circle()
                                .stroke(Color.appAccent, lineWidth: 2)
                                .frame(width: noteSize + 4, height: noteSize + 4)
                        }
                        .position(x: x, y: note.y)
                        .highPriorityGesture(gesture)
                    }

                    if session.ghostReplayEnabled {
                        ForEach(Array(model.ghostPoints.enumerated()), id: \.offset) { _, point in
                            Circle()
                                .stroke(Color.appAccent.opacity(0.6), lineWidth: 1)
                                .frame(width: 18, height: 18)
                                .position(point)
                                .allowsHitTesting(false)
                        }
                    }

                    laneMarkers(width: w, height: h)
                }
                .frame(width: w, height: h, alignment: .topLeading)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 4)
                .onAppear {
                    model.configure(with: session)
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
                Text("Symphonic Slide")
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
            }
        }
        .redFlash(trigger: model.flashTrigger)
        .fullScreenCover(isPresented: $showResult) {
            GameResultView(
                success: resultSuccess,
                stars: resultStars,
                metricTitle: "Alignment",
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

    private func slidePaths(width: CGFloat, height: CGFloat) -> some View {
        Canvas { context, size in
            let targets = (0 ..< 4).map { i in
                CGPoint(x: size.width * (0.14 + CGFloat(i) * 0.24), y: size.height - 26)
            }
            for t in targets {
                var path = Path()
                path.move(to: CGPoint(x: t.x, y: 24))
                path.addQuadCurve(
                    to: t,
                    control: CGPoint(x: t.x * 0.6 + size.width * 0.2, y: size.height * 0.45)
                )
                context.stroke(path, with: .color(.appAccent.opacity(0.45)), lineWidth: 2)
            }
        }
        .frame(width: width, height: height)
        .allowsHitTesting(false)
    }

    private func laneMarkers(width: CGFloat, height: CGFloat) -> some View {
        HStack {
            ForEach(0 ..< 4, id: \.self) { i in
                Text("T\(i + 1)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.appTextSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(width: width)
        .offset(y: height - 18)
        .allowsHitTesting(false)
    }

    private func presentResult() {
        guard !hasRecorded else { return }
        hasRecorded = true
        let before = progress.achievementSnapshot()
        let won = model.phase == .won
        let stars = won ? StarTier.from(accuracy: model.accuracy) : 0
        if !session.practiceMode {
            progress.recordSessionCompleted(
                activity: .symphonicSlide,
                difficulty: difficulty,
                levelIndex: model.levelIndex,
                starsEarned: stars,
                playSeconds: model.playTimeSeconds(),
                won: won
            )
            progress.recordLeaderboard(
                activity: .symphonicSlide,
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
