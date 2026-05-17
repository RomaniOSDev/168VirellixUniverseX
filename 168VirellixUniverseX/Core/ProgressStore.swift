import Foundation
import Combine

enum SessionGoal: String, CaseIterable, Identifiable, Codable {
    case accuracy
    case noMiss
    case threeStars

    var id: String { rawValue }

    var title: String {
        switch self {
        case .accuracy: return "Accuracy"
        case .noMiss: return "No Miss"
        case .threeStars: return "3 Stars"
        }
    }
}

enum ThemeVariant: String, CaseIterable, Identifiable, Codable {
    case ocean
    case dusk
    case pulse

    var id: String { rawValue }
}

struct SessionOptions: Codable, Hashable {
    var practiceMode: Bool
    var adaptiveDifficulty: Bool
    var ghostReplayEnabled: Bool
    var goal: SessionGoal

    static let `default` = SessionOptions(
        practiceMode: false,
        adaptiveDifficulty: false,
        ghostReplayEnabled: true,
        goal: .accuracy
    )
}

struct DailyChallenge: Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let description: String
    let target: Int
    let rewardStars: Int
    var progress: Int
    var claimed: Bool

    var isComplete: Bool { progress >= target }
}

struct LeaderboardEntry: Identifiable, Hashable, Codable {
    let id: UUID
    let activityId: String
    let difficulty: String
    let stars: Int
    let accuracyPercent: Int
    let bestCombo: Int
    let timestamp: TimeInterval
}

struct PostLevelAnalytics: Hashable {
    let earlyTaps: Int
    let lateTaps: Int
    let missLeftZone: Int
    let missRightZone: Int
    let hardestSegment: String
    let bestCombo: Int
}

enum ActivityId: String, CaseIterable, Identifiable {
    case symphonyTaps
    case symphonicSlide
    case harmonyCascade

    var id: String { rawValue }

    var title: String {
        switch self {
        case .symphonyTaps: return "Symphony Taps"
        case .symphonicSlide: return "Symphonic Slide"
        case .harmonyCascade: return "Harmony Cascade"
        }
    }

    var subtitle: String {
        switch self {
        case .symphonyTaps: return "Catch every beat along the staff."
        case .symphonicSlide: return "Guide tones along curved orchestral paths."
        case .harmonyCascade: return "Hold and release with precise timing."
        }
    }
}

enum Difficulty: String, CaseIterable, Identifiable {
    case easy
    case normal
    case hard

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy: return "Easy"
        case .normal: return "Normal"
        case .hard: return "Hard"
        }
    }
}

@MainActor
final class ProgressStore: ObservableObject {
    private let defaults: UserDefaults

    private enum Key {
        static let hasSeenOnboarding = "hasSeenOnboarding"
        static let totalActivitiesPlayed = "totalActivitiesPlayed"
        static let totalStarsEarned = "totalStarsEarned"
        static let totalPlayTimeSeconds = "totalPlayTimeSeconds"
        static let starsJSON = "starsJSON"
        static let unlockedJSON = "unlockedJSON"
        static let streakCount = "streakCount"
        static let lastStreakDay = "lastStreakDay"
        static let calibrationTapTolerance = "calibrationTapTolerance"
        static let calibrationTimingTolerance = "calibrationTimingTolerance"
        static let accessibilityLargeTargets = "accessibilityLargeTargets"
        static let accessibilityHighContrast = "accessibilityHighContrast"
        static let accessibilityReduceMotion = "accessibilityReduceMotion"
        static let themeVariant = "themeVariant"
        static let sessionOptions = "sessionOptions"
        static let dailyChallenges = "dailyChallenges"
        static let dailyChallengesDate = "dailyChallengesDate"
        static let leaderboard = "leaderboard"
    }

    @Published private(set) var hasSeenOnboarding: Bool
    @Published private(set) var totalActivitiesPlayed: Int
    @Published private(set) var totalStarsEarned: Int
    @Published private(set) var totalPlayTimeSeconds: Int
    @Published private(set) var streakCount: Int
    @Published var calibrationTapTolerance: Double
    @Published var calibrationTimingTolerance: Double
    @Published var accessibilityLargeTargets: Bool
    @Published var accessibilityHighContrast: Bool
    @Published var accessibilityReduceMotion: Bool
    @Published var themeVariant: ThemeVariant
    @Published var sessionOptions: SessionOptions
    @Published private(set) var dailyChallenges: [DailyChallenge]
    @Published private(set) var leaderboard: [LeaderboardEntry]

    private var starsMap: [String: [String: [Int: Int]]]
    private var unlockedMap: [String: [String: Int]]

    init(userDefaults: UserDefaults = .standard) {
        defaults = userDefaults
        hasSeenOnboarding = userDefaults.bool(forKey: Key.hasSeenOnboarding)
        totalActivitiesPlayed = userDefaults.integer(forKey: Key.totalActivitiesPlayed)
        totalStarsEarned = userDefaults.integer(forKey: Key.totalStarsEarned)
        totalPlayTimeSeconds = userDefaults.integer(forKey: Key.totalPlayTimeSeconds)
        streakCount = userDefaults.integer(forKey: Key.streakCount)
        calibrationTapTolerance = userDefaults.object(forKey: Key.calibrationTapTolerance) as? Double ?? 20.0
        calibrationTimingTolerance = userDefaults.object(forKey: Key.calibrationTimingTolerance) as? Double ?? 0.2
        accessibilityLargeTargets = userDefaults.bool(forKey: Key.accessibilityLargeTargets)
        accessibilityHighContrast = userDefaults.bool(forKey: Key.accessibilityHighContrast)
        accessibilityReduceMotion = userDefaults.bool(forKey: Key.accessibilityReduceMotion)
        if let rawTheme = userDefaults.string(forKey: Key.themeVariant),
           let parsedTheme = ThemeVariant(rawValue: rawTheme) {
            themeVariant = parsedTheme
        } else {
            themeVariant = .ocean
        }
        if let data = userDefaults.data(forKey: Key.sessionOptions),
           let decoded = try? JSONDecoder().decode(SessionOptions.self, from: data) {
            sessionOptions = decoded
        } else {
            sessionOptions = .default
        }
        if let data = userDefaults.data(forKey: Key.dailyChallenges),
           let decoded = try? JSONDecoder().decode([DailyChallenge].self, from: data) {
            dailyChallenges = decoded
        } else {
            dailyChallenges = []
        }
        if let data = userDefaults.data(forKey: Key.leaderboard),
           let decoded = try? JSONDecoder().decode([LeaderboardEntry].self, from: data) {
            leaderboard = decoded
        } else {
            leaderboard = []
        }

        if let data = userDefaults.data(forKey: Key.starsJSON),
           let decoded = try? JSONDecoder().decode([String: [String: [String: Int]]].self, from: data) {
            var nested: [String: [String: [Int: Int]]] = [:]
            for (a, inner) in decoded {
                var layer: [String: [Int: Int]] = [:]
                for (d, levels) in inner {
                    var idxMap: [Int: Int] = [:]
                    for (k, v) in levels {
                        if let idx = Int(k) { idxMap[idx] = v }
                    }
                    layer[d] = idxMap
                }
                nested[a] = layer
            }
            starsMap = nested
        } else {
            starsMap = ProgressStore.makeInitialStarsMap()
        }

        if let data = userDefaults.data(forKey: Key.unlockedJSON),
           let decoded = try? JSONDecoder().decode([String: [String: Int]].self, from: data) {
            unlockedMap = decoded
        } else {
            unlockedMap = ProgressStore.makeInitialUnlockedMap()
        }

        refreshDailyChallengesIfNeeded()
    }

    private static func makeInitialStarsMap() -> [String: [String: [Int: Int]]] {
        var map: [String: [String: [Int: Int]]] = [:]
        for activity in ActivityId.allCases {
            map[activity.rawValue] = [:]
            for difficulty in Difficulty.allCases {
                map[activity.rawValue]?[difficulty.rawValue] = [:]
            }
        }
        return map
    }

    private static func makeInitialUnlockedMap() -> [String: [String: Int]] {
        var map: [String: [String: Int]] = [:]
        for activity in ActivityId.allCases {
            map[activity.rawValue] = [:]
            for difficulty in Difficulty.allCases {
                map[activity.rawValue]?[difficulty.rawValue] = 0
            }
        }
        return map
    }

    func setHasSeenOnboarding(_ value: Bool) {
        hasSeenOnboarding = value
        defaults.set(value, forKey: Key.hasSeenOnboarding)
        objectWillChange.send()
    }

    func setSessionOptions(_ options: SessionOptions) {
        sessionOptions = options
        if let data = try? JSONEncoder().encode(options) {
            defaults.set(data, forKey: Key.sessionOptions)
        }
    }

    func setThemeVariant(_ variant: ThemeVariant) {
        themeVariant = variant
        defaults.set(variant.rawValue, forKey: Key.themeVariant)
    }

    func updateCalibration(tapTolerance: Double, timingTolerance: Double) {
        calibrationTapTolerance = min(44, max(10, tapTolerance))
        calibrationTimingTolerance = min(0.45, max(0.08, timingTolerance))
        defaults.set(calibrationTapTolerance, forKey: Key.calibrationTapTolerance)
        defaults.set(calibrationTimingTolerance, forKey: Key.calibrationTimingTolerance)
    }

    func setAccessibility(largeTargets: Bool, highContrast: Bool, reduceMotion: Bool) {
        accessibilityLargeTargets = largeTargets
        accessibilityHighContrast = highContrast
        accessibilityReduceMotion = reduceMotion
        defaults.set(largeTargets, forKey: Key.accessibilityLargeTargets)
        defaults.set(highContrast, forKey: Key.accessibilityHighContrast)
        defaults.set(reduceMotion, forKey: Key.accessibilityReduceMotion)
    }

    func stars(for activity: ActivityId, difficulty: Difficulty, levelIndex: Int) -> Int {
        starsMap[activity.rawValue]?[difficulty.rawValue]?[levelIndex] ?? 0
    }

    func highestUnlockedIndex(for activity: ActivityId, difficulty: Difficulty) -> Int {
        unlockedMap[activity.rawValue]?[difficulty.rawValue] ?? 0
    }

    func isLevelUnlocked(activity: ActivityId, difficulty: Difficulty, levelIndex: Int) -> Bool {
        levelIndex <= highestUnlockedIndex(for: activity, difficulty: difficulty)
    }

    func addPlayTime(_ seconds: Int) {
        guard seconds > 0 else { return }
        totalPlayTimeSeconds += seconds
        defaults.set(totalPlayTimeSeconds, forKey: Key.totalPlayTimeSeconds)
        objectWillChange.send()
    }

    func recordSessionCompleted(
        activity: ActivityId,
        difficulty: Difficulty,
        levelIndex: Int,
        starsEarned: Int,
        playSeconds: Int,
        won: Bool
    ) {
        if playSeconds > 0 {
            addPlayTime(playSeconds)
        }

        if won {
            let previousStars = stars(for: activity, difficulty: difficulty, levelIndex: levelIndex)
            let merged = max(previousStars, starsEarned)
            applyStars(merged, activity: activity, difficulty: difficulty, levelIndex: levelIndex)

            if starsEarned > previousStars {
                totalStarsEarned += (starsEarned - previousStars)
            }

            let unlockNextThreshold = 1
            if starsEarned >= unlockNextThreshold {
                let currentHigh = highestUnlockedIndex(for: activity, difficulty: difficulty)
                if levelIndex == currentHigh && levelIndex < 4 {
                    unlockedMap[activity.rawValue]?[difficulty.rawValue] = levelIndex + 1
                }
            }
        }

        totalActivitiesPlayed += 1
        defaults.set(totalActivitiesPlayed, forKey: Key.totalActivitiesPlayed)
        defaults.set(totalStarsEarned, forKey: Key.totalStarsEarned)

        persistMaps()
        updateStreakForPlayDay()
        updateDailyChallengeProgress(activity: activity, starsEarned: starsEarned, won: won)

        objectWillChange.send()
    }

    func addBonusStars(_ stars: Int) {
        guard stars > 0 else { return }
        totalStarsEarned += stars
        defaults.set(totalStarsEarned, forKey: Key.totalStarsEarned)
        objectWillChange.send()
    }

    func recordLeaderboard(
        activity: ActivityId,
        difficulty: Difficulty,
        stars: Int,
        accuracy: Double,
        bestCombo: Int
    ) {
        let entry = LeaderboardEntry(
            id: UUID(),
            activityId: activity.rawValue,
            difficulty: difficulty.rawValue,
            stars: stars,
            accuracyPercent: Int((accuracy * 100).rounded()),
            bestCombo: bestCombo,
            timestamp: Date().timeIntervalSince1970
        )
        leaderboard.append(entry)
        leaderboard.sort {
            if $0.stars != $1.stars { return $0.stars > $1.stars }
            if $0.accuracyPercent != $1.accuracyPercent { return $0.accuracyPercent > $1.accuracyPercent }
            return $0.timestamp > $1.timestamp
        }
        if leaderboard.count > 60 {
            leaderboard = Array(leaderboard.prefix(60))
        }
        persistLeaderboard()
    }

    func topLeaderboard(for activity: ActivityId, difficulty: Difficulty, limit: Int = 5) -> [LeaderboardEntry] {
        let filtered = leaderboard.filter { $0.activityId == activity.rawValue && $0.difficulty == difficulty.rawValue }
        return Array(filtered.prefix(max(1, limit)))
    }

    private func applyStars(_ value: Int, activity: ActivityId, difficulty: Difficulty, levelIndex: Int) {
        if starsMap[activity.rawValue] == nil {
            starsMap[activity.rawValue] = [:]
        }
        if starsMap[activity.rawValue]?[difficulty.rawValue] == nil {
            starsMap[activity.rawValue]?[difficulty.rawValue] = [:]
        }
        starsMap[activity.rawValue]?[difficulty.rawValue]?[levelIndex] = value
    }

    private func persistMaps() {
        var encodedStars: [String: [String: [String: Int]]] = [:]
        for (a, inner) in starsMap {
            var layer: [String: [String: Int]] = [:]
            for (d, levels) in inner {
                var stringMap: [String: Int] = [:]
                for (idx, v) in levels {
                    stringMap[String(idx)] = v
                }
                layer[d] = stringMap
            }
            encodedStars[a] = layer
        }
        if let data = try? JSONEncoder().encode(encodedStars) {
            defaults.set(data, forKey: Key.starsJSON)
        }
        if let data = try? JSONEncoder().encode(unlockedMap) {
            defaults.set(data, forKey: Key.unlockedJSON)
        }
    }

    private func persistLeaderboard() {
        if let data = try? JSONEncoder().encode(leaderboard) {
            defaults.set(data, forKey: Key.leaderboard)
        }
    }

    private func refreshDailyChallengesIfNeeded() {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        let today = formatter.string(from: Date())
        let savedDay = defaults.string(forKey: Key.dailyChallengesDate)
        guard savedDay != today || dailyChallenges.isEmpty else { return }

        dailyChallenges = makeChallenges(for: today)
        defaults.set(today, forKey: Key.dailyChallengesDate)
        if let data = try? JSONEncoder().encode(dailyChallenges) {
            defaults.set(data, forKey: Key.dailyChallenges)
        }
    }

    private func makeChallenges(for todayKey: String) -> [DailyChallenge] {
        struct Variant {
            let slug: String
            let title: String
            let description: String
            let target: Int
            let rewardStars: Int
        }

        let variants: [Variant] = [
            Variant(slug: "daily-stars", title: "Star Sprint", description: "Earn STARS ⭐ in any activities.", target: 4, rewardStars: 2),
            Variant(slug: "daily-harmony", title: "Harmony Focus", description: "Win rounds in Harmony Cascade.", target: 2, rewardStars: 2),
            Variant(slug: "daily-accuracy", title: "Precision Pace", description: "Complete rounds with at least 2 stars.", target: 2, rewardStars: 3),
        ]

        let seed = abs(todayKey.hashValue)
        var picked: [DailyChallenge] = []
        for i in 0 ..< 3 {
            let idx = (seed + i * 7) % variants.count
            let v = variants[idx]
            picked.append(
                DailyChallenge(
                    id: "\(v.slug)-\(todayKey)-\(i)",
                    title: v.title,
                    description: v.description,
                    target: v.target,
                    rewardStars: v.rewardStars,
                    progress: 0,
                    claimed: false
                )
            )
        }
        return picked
    }

    private func updateDailyChallengeProgress(activity: ActivityId, starsEarned: Int, won: Bool) {
        refreshDailyChallengesIfNeeded()
        guard !dailyChallenges.isEmpty else { return }
        var updated = dailyChallenges
        for idx in updated.indices {
            let id = updated[idx].id
            if id.contains("daily-stars"), starsEarned > 0 {
                updated[idx].progress += starsEarned
            } else if id.contains("daily-harmony"), activity == .harmonyCascade, won {
                updated[idx].progress += 1
            } else if id.contains("daily-accuracy"), won, starsEarned >= 2 {
                updated[idx].progress += 1
            }
        }
        dailyChallenges = updated
        if let data = try? JSONEncoder().encode(updated) {
            defaults.set(data, forKey: Key.dailyChallenges)
        }
    }

    @discardableResult
    func claimChallenge(id: String) -> Int {
        refreshDailyChallengesIfNeeded()
        guard let idx = dailyChallenges.firstIndex(where: { $0.id == id }) else { return 0 }
        guard dailyChallenges[idx].isComplete, !dailyChallenges[idx].claimed else { return 0 }
        dailyChallenges[idx].claimed = true
        let reward = dailyChallenges[idx].rewardStars
        addBonusStars(reward)
        if let data = try? JSONEncoder().encode(dailyChallenges) {
            defaults.set(data, forKey: Key.dailyChallenges)
        }
        return reward
    }

    private func updateStreakForPlayDay() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        let todayString = formatter.string(from: today)

        guard let lastRaw = defaults.string(forKey: Key.lastStreakDay),
              let lastDate = formatter.date(from: lastRaw) else {
            defaults.set(todayString, forKey: Key.lastStreakDay)
            streakCount = max(streakCount, 1)
            defaults.set(streakCount, forKey: Key.streakCount)
            return
        }

        let lastStart = calendar.startOfDay(for: lastDate)

        if calendar.isDate(today, inSameDayAs: lastStart) {
            return
        }

        if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
           calendar.isDate(yesterday, inSameDayAs: lastStart) {
            streakCount += 1
        } else if calendar.compare(lastStart, to: today, toGranularity: .day) == .orderedAscending {
            streakCount = 1
        }

        defaults.set(todayString, forKey: Key.lastStreakDay)
        defaults.set(streakCount, forKey: Key.streakCount)
    }

    func resetAllProgress() {
        defaults.removeObject(forKey: Key.hasSeenOnboarding)
        defaults.removeObject(forKey: Key.totalActivitiesPlayed)
        defaults.removeObject(forKey: Key.totalStarsEarned)
        defaults.removeObject(forKey: Key.totalPlayTimeSeconds)
        defaults.removeObject(forKey: Key.starsJSON)
        defaults.removeObject(forKey: Key.unlockedJSON)
        defaults.removeObject(forKey: Key.streakCount)
        defaults.removeObject(forKey: Key.lastStreakDay)
        defaults.removeObject(forKey: Key.dailyChallenges)
        defaults.removeObject(forKey: Key.dailyChallengesDate)
        defaults.removeObject(forKey: Key.leaderboard)

        hasSeenOnboarding = false
        totalActivitiesPlayed = 0
        totalStarsEarned = 0
        totalPlayTimeSeconds = 0
        streakCount = 0
        starsMap = ProgressStore.makeInitialStarsMap()
        unlockedMap = ProgressStore.makeInitialUnlockedMap()
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        let todayKey = formatter.string(from: Date())
        dailyChallenges = makeChallenges(for: todayKey)
        defaults.set(todayKey, forKey: Key.dailyChallengesDate)
        if let data = try? JSONEncoder().encode(dailyChallenges) {
            defaults.set(data, forKey: Key.dailyChallenges)
        }
        leaderboard = []
        defaults.removeObject(forKey: Key.leaderboard)

        NotificationCenter.default.post(name: .progressReset, object: nil)
        objectWillChange.send()
    }

    var allLevelsUnlockedFlag: Bool {
        for activity in ActivityId.allCases {
            for difficulty in Difficulty.allCases {
                if highestUnlockedIndex(for: activity, difficulty: difficulty) < 4 {
                    return false
                }
            }
        }
        return true
    }

    var hasEarnedThreeStarsOnAnyLevel: Bool {
        for activity in ActivityId.allCases {
            for difficulty in Difficulty.allCases {
                guard let levels = starsMap[activity.rawValue]?[difficulty.rawValue] else { continue }
                for (_, v) in levels where v >= 3 {
                    return true
                }
            }
        }
        return false
    }

    func formattedPlayTime() -> String {
        let total = totalPlayTimeSeconds
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        return "\(hours)h \(minutes)m"
    }

    struct AchievementSnapshot: Hashable {
        let firstStar: Bool
        let melodyMaster: Bool
        let timeWellSpent: Bool
        let rhythmStreak: Bool
        let allLevels: Bool
        let topPerformance: Bool
        let guidedJourney: Bool
        let starCollector: Bool
    }

    func achievementSnapshot() -> AchievementSnapshot {
        AchievementSnapshot(
            firstStar: totalStarsEarned >= 1,
            melodyMaster: totalActivitiesPlayed >= 10,
            timeWellSpent: totalPlayTimeSeconds >= 3600,
            rhythmStreak: streakCount >= 3,
            allLevels: allLevelsUnlockedFlag,
            topPerformance: hasEarnedThreeStarsOnAnyLevel,
            guidedJourney: hasSeenOnboarding,
            starCollector: totalStarsEarned >= 25
        )
    }
}
