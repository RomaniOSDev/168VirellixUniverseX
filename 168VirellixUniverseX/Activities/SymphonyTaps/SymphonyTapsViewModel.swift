import AudioToolbox
import Combine
import SwiftUI
import UIKit

final class SymphonyTapsViewModel: ObservableObject {
    enum Phase {
        case idle
        case playing
        case won
        case lost
    }

    struct TapNote: Identifiable, Equatable {
        let id: UUID
        let lane: Int
        let spawnTime: TimeInterval
        var isHit: Bool
    }

    let difficulty: Difficulty
    private(set) var levelIndex: Int

    @Published private(set) var noteSchedule: [TapNote] = []
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var wrongTaps: Int = 0
    @Published private(set) var currentCombo: Int = 0
    @Published private(set) var bestCombo: Int = 0
    @Published private(set) var sceneElapsed: TimeInterval = 0
    @Published var playSurfaceHeight: CGFloat = 600
    @Published var flashTrigger = UUID()
    @Published private(set) var ghostPoints: [CGPoint] = []
    @Published private(set) var earlyTaps: Int = 0
    @Published private(set) var lateTaps: Int = 0
    @Published private(set) var missLeftZone: Int = 0
    @Published private(set) var missRightZone: Int = 0

    private var startDate: Date?
    private var cancellable: AnyCancellable?
    private var playTimeAccumulated: TimeInterval = 0
    private var lastTick: Date?

    private let travelTime: TimeInterval = 2.0

    var targetY: CGFloat { playSurfaceHeight * 0.5 }
    private var tolerance: CGFloat = 22
    private var practiceMode = false
    private var adaptiveDifficulty = false
    private var ghostReplayEnabled = true
    private(set) var sessionGoal: SessionGoal = .accuracy

    init(difficulty: Difficulty, levelIndex: Int) {
        self.difficulty = difficulty
        self.levelIndex = levelIndex
    }

    var dropInterval: TimeInterval {
        switch difficulty {
        case .easy: return 1.5
        case .normal: return 1.0
        case .hard: return 0.7
        }
    }

    private var noteCount: Int { 6 + levelIndex * 2 }

    func start() {
        resetScheduling()
        phase = .playing
        startDate = Date()
        lastTick = startDate
        playTimeAccumulated = 0
        wrongTaps = 0
        currentCombo = 0
        bestCombo = 0
        sceneElapsed = 0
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

    func configure(with session: SessionOptions, tapTolerance: Double) {
        practiceMode = session.practiceMode
        adaptiveDifficulty = session.adaptiveDifficulty
        ghostReplayEnabled = session.ghostReplayEnabled
        sessionGoal = session.goal
        tolerance = CGFloat(max(10, min(44, tapTolerance)))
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

    private func resetScheduling() {
        var list: [TapNote] = []
        let count = noteCount
        var t: TimeInterval = 0.8
        var i = 0
        var spawned = 0
        while spawned < count {
            let lane = [0, 1, 2, 3][i % 4]
            list.append(TapNote(id: UUID(), lane: lane, spawnTime: t, isHit: false))
            spawned += 1
            if i % 5 == 4, spawned < count {
                let extraLane = (lane + 1) % 4
                list.append(TapNote(id: UUID(), lane: extraLane, spawnTime: t, isHit: false))
                spawned += 1
            }
            i += 1
            let adaptive = adaptiveDifficulty ? (1.0 - min(0.2, Double(bestCombo) * 0.005)) : 1.0
            t += dropInterval * adaptive
        }
        noteSchedule = list
    }

    private func tick(at date: Date) {
        guard phase == .playing, let start = startDate else { return }
        if let last = lastTick {
            playTimeAccumulated += date.timeIntervalSince(last)
        }
        lastTick = date

        let elapsed = date.timeIntervalSince(start)
        sceneElapsed = elapsed

        for n in noteSchedule where !n.isHit {
            guard elapsed >= n.spawnTime else { continue }
            let y = yPosition(spawnTime: n.spawnTime, elapsed: elapsed)
            if y > targetY + tolerance * 2 {
                triggerMiss(noteX: CGFloat(n.lane) * 90)
                return
            }
        }

        if !noteSchedule.isEmpty, noteSchedule.allSatisfy(\.isHit) {
            phase = .won
            stopTimers()
        }
    }

    func yPosition(spawnTime: TimeInterval, elapsed: TimeInterval) -> CGFloat {
        let dt = elapsed - spawnTime
        guard dt >= 0 else { return -60 }
        let dist = targetY + 60
        let p = min(1.0, dt / travelTime)
        return -60 + dist * CGFloat(p)
    }

    func handleTap(at location: CGPoint, laneWidth: CGFloat, originX: CGFloat) {
        guard phase == .playing, let start = startDate else { return }
        let lane = Int(floor((location.x - originX) / laneWidth))
        guard lane >= 0 && lane < 4 else {
            registerWrongTap()
            return
        }
        let elapsed = Date().timeIntervalSince(start)
        var hitIndex: Int?
        for idx in noteSchedule.indices {
            guard noteSchedule[idx].lane == lane, noteSchedule[idx].isHit == false else { continue }
            let y = yPosition(spawnTime: noteSchedule[idx].spawnTime, elapsed: elapsed)
            if abs(y - targetY) <= tolerance {
                hitIndex = idx
                break
            }
        }
        if let idx = hitIndex {
            var arr = noteSchedule
            arr[idx].isHit = true
            noteSchedule = arr
            currentCombo += 1
            bestCombo = max(bestCombo, currentCombo)
            GameSounds.success()
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            if ghostReplayEnabled {
                let hitX = originX + laneWidth * (CGFloat(lane) + 0.5)
                ghostPoints.append(CGPoint(x: hitX, y: targetY))
            }
            if noteSchedule.allSatisfy(\.isHit) {
                phase = .won
                stopTimers()
            }
        } else {
            currentCombo = 0
            if location.y < targetY { earlyTaps += 1 } else { lateTaps += 1 }
            registerWrongTap()
        }
    }

    private func registerWrongTap() {
        wrongTaps += 1
        currentCombo = 0
        GameSounds.fail()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        flashTrigger = UUID()
        HapticKit.error()
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        if wrongTaps >= 3 && !practiceMode {
            phase = .lost
            stopTimers()
        }
    }

    private func triggerMiss(noteX: CGFloat) {
        currentCombo = 0
        if noteX < playSurfaceHeight * 0.3 {
            missLeftZone += 1
        } else {
            missRightZone += 1
        }
        guard !practiceMode else { return }
        phase = .lost
        stopTimers()
        GameSounds.fail()
        flashTrigger = UUID()
        HapticKit.error()
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    var accuracy: Double {
        guard !noteSchedule.isEmpty else { return 0 }
        let hits = Double(noteSchedule.filter(\.isHit).count)
        return hits / Double(noteSchedule.count)
    }

    var goalCompleted: Bool {
        switch sessionGoal {
        case .accuracy:
            return accuracy >= 0.85
        case .noMiss:
            return wrongTaps == 0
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
            hardestSegment: hardestSegmentLabel(),
            bestCombo: bestCombo
        )
    }

    private func hardestSegmentLabel() -> String {
        if lateTaps > earlyTaps && lateTaps > 0 { return "Late responses" }
        if earlyTaps > 0 { return "Early responses" }
        if missLeftZone > missRightZone { return "Left zone misses" }
        if missRightZone > 0 { return "Right zone misses" }
        return "Balanced rhythm"
    }

    func playTimeSeconds() -> Int {
        Int(playTimeAccumulated.rounded())
    }

    func goToNextLevel() {
        guard levelIndex < 4 else { return }
        levelIndex += 1
        restart()
    }

    deinit {
        cancellable?.cancel()
    }
}
