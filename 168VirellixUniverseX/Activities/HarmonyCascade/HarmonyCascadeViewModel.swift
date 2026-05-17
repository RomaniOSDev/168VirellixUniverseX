import AudioToolbox
import Combine
import SwiftUI
import UIKit

final class HarmonyCascadeViewModel: ObservableObject {
    enum Phase {
        case idle
        case playing
        case won
        case lost
    }

    struct CascadeNote: Identifiable, Equatable {
        let id: UUID
        let centerX: CGFloat
        let targetHold: TimeInterval
        let fallSeconds: CGFloat
        var y: CGFloat
        var settled: Bool
        var success: Bool
    }

    let difficulty: Difficulty
    private(set) var levelIndex: Int

    @Published private(set) var notes: [CascadeNote] = []
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var misses: Int = 0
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
    @Published private(set) var sceneElapsed: TimeInterval = 0

    private var startDate: Date?
    private var cancellable: AnyCancellable?
    private var playTimeAccumulated: TimeInterval = 0
    private var lastTick: Date?
    private var pressStart: Date?
    private var activeNoteID: UUID?

    private let maxMisses = 5
    private var holdWindow: TimeInterval = 0.2
    private var practiceMode = false
    private var adaptiveDifficulty = false
    private var ghostReplayEnabled = true
    private(set) var sessionGoal: SessionGoal = .accuracy

    init(difficulty: Difficulty, levelIndex: Int) {
        self.difficulty = difficulty
        self.levelIndex = levelIndex
    }

    func configure(with session: SessionOptions, timingTolerance: Double) {
        practiceMode = session.practiceMode
        adaptiveDifficulty = session.adaptiveDifficulty
        ghostReplayEnabled = session.ghostReplayEnabled
        sessionGoal = session.goal
        holdWindow = max(0.08, min(0.45, timingTolerance))
    }

    private var noteCount: Int { 5 + levelIndex }

    var captureY: CGFloat { boardHeight * 0.82 }

    private func randomFallDuration() -> CGFloat {
        switch difficulty {
        case .easy:
            return CGFloat.random(in: 3 ... 5)
        case .normal:
            return CGFloat.random(in: 2 ... 4)
        case .hard:
            return CGFloat.random(in: 1 ... 3)
        }
    }

    private func randomHold() -> TimeInterval {
        TimeInterval.random(in: 0.35 ... 1.1)
    }

    func start() {
        rebuild()
        phase = .playing
        misses = 0
        pressStart = nil
        activeNoteID = nil
        startDate = Date()
        lastTick = startDate
        playTimeAccumulated = 0
        sceneElapsed = 0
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

    private func rebuild() {
        let span = max(80, boardWidth - 80)
        var list: [CascadeNote] = []
        for i in 0 ..< noteCount {
            let fall = randomFallDuration()
            let y: CGFloat = -40 - CGFloat(i) * 48
            let cx = 40 + CGFloat((i * 47) % Int(span)) + CGFloat.random(in: 0 ... 12)
            list.append(
                CascadeNote(
                    id: UUID(),
                    centerX: min(boardWidth - 40, max(40, cx)),
                    targetHold: randomHold(),
                    fallSeconds: fall,
                    y: y,
                    settled: false,
                    success: false
                )
            )
        }
        notes = list
    }

    private func tick(at date: Date) {
        guard phase == .playing, let start = startDate else { return }

        let dt: CGFloat
        if let last = lastTick {
            let interval = date.timeIntervalSince(last)
            playTimeAccumulated += interval
            dt = CGFloat(interval)
        } else {
            dt = 0
        }
        lastTick = date
        sceneElapsed = date.timeIntervalSince(start)

        var next = notes
        for idx in next.indices where !next[idx].settled {
            let adaptiveBoost: CGFloat = adaptiveDifficulty ? 1 + min(0.2, CGFloat(bestCombo) * 0.015) : 1
            let speed = (captureY + 120) / next[idx].fallSeconds
            next[idx].y += speed * dt * adaptiveBoost
        }
        notes = next

        var bumped = notes
        for idx in bumped.indices where !bumped[idx].settled {
            if bumped[idx].y > boardHeight + 20 {
                registerMiss(at: idx, buffer: &bumped)
            }
        }
        notes = bumped

        if misses >= maxMisses {
            failRun()
            return
        }
        evaluateRoundComplete()
    }

    private func evaluateRoundComplete() {
        guard phase == .playing else { return }
        guard notes.allSatisfy(\.settled), !notes.isEmpty else { return }
        // Per game rules, run fails only when misses reach 5.
        if misses >= maxMisses {
            failRun()
            return
        }
        phase = .won
        stopTimers()
    }

    private func registerMiss(at idx: Int, buffer: inout [CascadeNote]) {
        guard idx < buffer.count, !buffer[idx].settled else { return }
        buffer[idx].settled = true
        buffer[idx].success = false
        currentCombo = 0
        if buffer[idx].centerX < boardWidth * 0.5 { missLeftZone += 1 } else { missRightZone += 1 }
        misses += 1
        GameSounds.fail()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        flashTrigger = UUID()
        HapticKit.error()
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    func touchBegan(noteID: UUID) {
        guard phase == .playing else { return }
        guard pressStart == nil && activeNoteID == nil else { return }
        guard let idx = notes.firstIndex(where: { $0.id == noteID && !$0.settled }) else { return }
        let ny = notes[idx].y
        if abs(ny - captureY) < 55 {
            pressStart = Date()
            activeNoteID = noteID
        }
    }

    func touchBegan(at point: CGPoint) {
        guard phase == .playing else { return }
        guard pressStart == nil && activeNoteID == nil else { return }

        let candidates = notes.filter { !$0.settled && abs($0.y - captureY) < 70 }
        guard let nearest = candidates.min(by: { lhs, rhs in
            let dl = hypot(lhs.centerX - point.x, lhs.y - point.y)
            let dr = hypot(rhs.centerX - point.x, rhs.y - point.y)
            return dl < dr
        }) else {
            return
        }

        let distance = hypot(nearest.centerX - point.x, nearest.y - point.y)
        guard distance <= 70 else { return }
        touchBegan(noteID: nearest.id)
    }

    func touchEnded(noteID: UUID) {
        guard phase == .playing else { return }
        guard noteID == activeNoteID, let start = pressStart else {
            pressStart = nil
            activeNoteID = nil
            return
        }
        pressStart = nil
        activeNoteID = nil

        guard let idx = notes.firstIndex(where: { $0.id == noteID && !$0.settled }) else { return }
        let hold = Date().timeIntervalSince(start)
        let target = notes[idx].targetHold
        var next = notes
        if abs(hold - target) <= holdWindow {
            next[idx].settled = true
            next[idx].success = true
            notes = next
            currentCombo += 1
            bestCombo = max(bestCombo, currentCombo)
            GameSounds.success()
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            if ghostReplayEnabled {
                ghostPoints.append(CGPoint(x: next[idx].centerX, y: captureY))
            }
        } else {
            if hold < target {
                earlyTaps += 1
            } else {
                lateTaps += 1
            }
            registerMiss(at: idx, buffer: &next)
            notes = next
        }

        if misses >= maxMisses {
            failRun()
            return
        }
        evaluateRoundComplete()
    }

    func touchEnded() {
        guard let activeNoteID else { return }
        touchEnded(noteID: activeNoteID)
    }

    private func failRun() {
        guard phase == .playing, !practiceMode else { return }
        phase = .lost
        stopTimers()
        GameSounds.fail()
        flashTrigger = UUID()
        HapticKit.error()
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    var accuracy: Double {
        guard !notes.isEmpty else { return 0 }
        let wins = Double(notes.filter { $0.success }.count)
        return wins / Double(notes.count)
    }

    var goalCompleted: Bool {
        switch sessionGoal {
        case .accuracy:
            return accuracy >= 0.85
        case .noMiss:
            return misses == 0
        case .threeStars:
            return StarTier.from(accuracy: accuracy) >= 3
        }
    }

    var analytics: PostLevelAnalytics {
        let hardest: String
        if lateTaps > earlyTaps && lateTaps > 0 {
            hardest = "Release timing"
        } else if earlyTaps > 0 {
            hardest = "Hold timing"
        } else {
            hardest = "Rhythm consistency"
        }
        return PostLevelAnalytics(
            earlyTaps: earlyTaps,
            lateTaps: lateTaps,
            missLeftZone: missLeftZone,
            missRightZone: missRightZone,
            hardestSegment: hardest,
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
