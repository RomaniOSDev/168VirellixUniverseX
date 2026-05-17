import AudioToolbox
import Combine
import SwiftUI
import UIKit

final class SymphonicSlideViewModel: ObservableObject {
    enum Phase {
        case idle
        case playing
        case won
        case lost
    }

    struct SlideNote: Identifiable, Equatable {
        let id: UUID
        let originX: CGFloat
        var dragOffset: CGFloat
        var y: CGFloat
        let targetTrack: Int
        var captured: Bool
    }

    let difficulty: Difficulty
    private(set) var levelIndex: Int

    @Published private(set) var notes: [SlideNote] = []
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var sceneMillis: Double = 0
    @Published private(set) var currentCombo: Int = 0
    @Published private(set) var bestCombo: Int = 0
    @Published private(set) var ghostPoints: [CGPoint] = []
    @Published private(set) var earlyTaps: Int = 0
    @Published private(set) var lateTaps: Int = 0
    @Published private(set) var missLeftZone: Int = 0
    @Published private(set) var missRightZone: Int = 0
    @Published var boardHeight: CGFloat = 600
    @Published var boardWidth: CGFloat = 360
    @Published var flashTrigger = UUID()

    private var startDate: Date?
    private var cancellable: AnyCancellable?
    private var playTimeAccumulated: TimeInterval = 0
    private var lastTick: Date?
    private var practiceMode = false
    private var adaptiveDifficulty = false
    private var ghostReplayEnabled = true
    private(set) var sessionGoal: SessionGoal = .accuracy

    private var pixelsPerSecond: CGFloat {
        switch difficulty {
        case .easy: return 100
        case .normal: return 150
        case .hard: return 200
        }
    }

    init(difficulty: Difficulty, levelIndex: Int) {
        self.difficulty = difficulty
        self.levelIndex = levelIndex
    }

    func configure(with session: SessionOptions) {
        practiceMode = session.practiceMode
        adaptiveDifficulty = session.adaptiveDifficulty
        ghostReplayEnabled = session.ghostReplayEnabled
        sessionGoal = session.goal
    }

    private var noteCount: Int { 4 + levelIndex }

    func bottomTargets() -> [CGFloat] {
        let w = boardWidth
        return (0 ..< 4).map { i in
            w * (0.14 + CGFloat(i) * 0.24)
        }
    }

    func start() {
        rebuildNotes()
        phase = .playing
        startDate = Date()
        lastTick = startDate
        playTimeAccumulated = 0
        currentCombo = 0
        bestCombo = 0
        ghostPoints = []
        earlyTaps = 0
        lateTaps = 0
        missLeftZone = 0
        missRightZone = 0

        cancellable = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] date in
                self?.tick(at: date)
            }
    }

    func stopTimers() {
        cancellable?.cancel()
        cancellable = nil
    }

    func restart() {
        stopTimers()
        phase = .idle
        start()
    }

    func goToNextLevel() {
        guard levelIndex < 4 else { return }
        levelIndex += 1
        restart()
    }

    private func rebuildNotes() {
        var list: [SlideNote] = []
        let w = boardWidth
        for i in 0 ..< noteCount {
            let track = i % 4
            let anchor = bottomTargets()[track]
            let jitter = CGFloat((i % 3) - 1) * 14
            let origin = anchor + jitter
            let y = -40 - CGFloat(i) * 55
            list.append(
                SlideNote(
                    id: UUID(),
                    originX: max(30, min(w - 30, origin)),
                    dragOffset: 0,
                    y: y,
                    targetTrack: track,
                    captured: false
                )
            )
        }
        notes = list
    }

    private func tick(at date: Date) {
        guard phase == .playing else { return }
        if let last = lastTick {
            playTimeAccumulated += date.timeIntervalSince(last)
            let dt = CGFloat(date.timeIntervalSince(last))
            var next = notes
            for idx in next.indices where !next[idx].captured {
                let adaptiveBoost: CGFloat = adaptiveDifficulty ? 1 + min(0.18, CGFloat(bestCombo) * 0.01) : 1
                next[idx].y += pixelsPerSecond * dt * adaptiveBoost
            }
            notes = next
        }
        lastTick = date
        if let start = startDate {
            sceneMillis = date.timeIntervalSince(start) * 1000
        }

        let bottomLine = boardHeight - 36
        var nextNotes = notes
        for idx in nextNotes.indices where !nextNotes[idx].captured {
            if nextNotes[idx].y > bottomLine {
                let targetX = bottomTargets()[nextNotes[idx].targetTrack]
                let currentX = nextNotes[idx].originX + nextNotes[idx].dragOffset
                if abs(currentX - targetX) < 38 {
                    nextNotes[idx].captured = true
                    currentCombo += 1
                    bestCombo = max(bestCombo, currentCombo)
                    GameSounds.success()
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    if ghostReplayEnabled {
                        ghostPoints.append(CGPoint(x: currentX, y: nextNotes[idx].y))
                    }
                } else {
                    currentCombo = 0
                    if currentX < targetX { missLeftZone += 1 } else { missRightZone += 1 }
                    failRun()
                    return
                }
            }
        }
        notes = nextNotes

        if notes.allSatisfy(\.captured), !notes.isEmpty {
            phase = .won
            stopTimers()
        }
    }

    private func failRun() {
        guard !practiceMode else { return }
        phase = .lost
        stopTimers()
        GameSounds.fail()
        flashTrigger = UUID()
        HapticKit.error()
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    func setDrag(noteID: UUID, translationWidth: CGFloat) {
        guard let idx = notes.firstIndex(where: { $0.id == noteID }) else { return }
        var next = notes
        let nx = next[idx].originX + translationWidth
        let clamped = min(boardWidth - 24, max(24, nx))
        next[idx].dragOffset = clamped - next[idx].originX
        if translationWidth < 0 {
            earlyTaps += 1
        } else if translationWidth > 0 {
            lateTaps += 1
        }
        notes = next
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    var accuracy: Double {
        guard !notes.isEmpty else { return 0 }
        let done = Double(notes.filter(\.captured).count)
        return done / Double(notes.count)
    }

    var goalCompleted: Bool {
        switch sessionGoal {
        case .accuracy:
            return accuracy >= 0.85
        case .noMiss:
            return phase != .lost
        case .threeStars:
            return StarTier.from(accuracy: accuracy) >= 3
        }
    }

    var analytics: PostLevelAnalytics {
        PostLevelAnalytics(
            earlyTaps: earlyTaps,
            lateTaps: lateTaps,
            missLeftZone: missLeftZone,
            missRightZone: missRightZone,
            hardestSegment: missLeftZone + missRightZone > 0 ? "Path alignment" : "Drag precision",
            bestCombo: bestCombo
        )
    }

    func playTimeSeconds() -> Int {
        Int(playTimeAccumulated.rounded())
    }

    deinit {
        cancellable?.cancel()
    }
}
