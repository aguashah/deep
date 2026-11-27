import Foundation
import SwiftData
import DeepCore

struct LessonOutcome {
    let title: String
    let isCheckpoint: Bool
    let average: Int
    let passed: Bool
    let passThreshold: Int
    let xpGained: Int
    let streakBefore: Int
    let streakAfter: Int
    let isNewBest: Bool
    var longestHold: Double = 0
    var newPB: Double? = nil
    var rankBefore: Rank = .forXP(0)
    var rankAfter: Rank = .forXP(0)
    var promoted: Bool { rankAfter.level > rankBefore.level }
}

@MainActor
enum ProgressStore {
    // MARK: Profiles

    static func allProfiles(_ ctx: ModelContext) -> [UserProfile] {
        (try? ctx.fetch(FetchDescriptor<UserProfile>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
    }

    /// The person currently training. Creates an unnamed one on first launch.
    static func profile(_ ctx: ModelContext) -> UserProfile {
        let all = allProfiles(ctx)
        if let p = all.first(where: \.isActive) { return p }
        if let p = all.first { p.isActive = true; try? ctx.save(); return p }
        let p = UserProfile()
        p.isActive = true
        ctx.insert(p)
        try? ctx.save()
        return p
    }

    static func switchTo(_ p: UserProfile, _ ctx: ModelContext) {
        for other in allProfiles(ctx) { other.isActive = other === p }
        try? ctx.save()
    }

    @discardableResult
    static func addProfile(named name: String, _ ctx: ModelContext) -> UserProfile {
        let p = UserProfile(name: name.trimmingCharacters(in: .whitespacesAndNewlines))
        p.colorIndex = allProfiles(ctx).count
        ctx.insert(p)
        switchTo(p, ctx)
        return p
    }

    /// Deletes a person and everything they recorded. Never deletes the last one.
    static func delete(_ p: UserProfile, _ ctx: ModelContext) {
        let all = allProfiles(ctx)
        guard all.count > 1 else { return }
        let wasActive = p.isActive
        ctx.delete(p)
        if wasActive, let next = all.first(where: { $0 !== p }) { next.isActive = true }
        try? ctx.save()
    }

    /// Let the app's colours catch up with the active person's rank (call when no session is on screen).
    static func syncTheme(_ ctx: ModelContext) {
        let p = profile(ctx)
        if p.themeTierRaw != p.rank.tier.rawValue {
            p.themeTierRaw = p.rank.tier.rawValue
            try? ctx.save()
        }
    }

    // MARK: Holds, load, streak

    /// Logs an open-ended hold. Returns the new PB if it beat the old one.
    @discardableResult
    static func logHold(_ seconds: Double, source: String, _ ctx: ModelContext) -> Double? {
        guard seconds >= 3 else { return nil }
        let user = profile(ctx)
        let isPB = seconds > user.pbSeconds
        let r = HoldRecord(seconds: seconds, source: source, wasPB: isPB && user.hasPB)
        ctx.insert(r); r.owner = user
        if isPB { user.pbSeconds = seconds.rounded() }
        try? ctx.save()
        return isPB ? seconds : nil
    }

    static func logLoad(_ intensity: Intensity, isLesson: Bool, _ ctx: ModelContext) {
        let user = profile(ctx)
        let l = LoadLog(intensity: intensity, isLesson: isLesson)
        ctx.insert(l); l.owner = user
        // Only the last few days matter for warnings.
        let cutoff = Date().addingTimeInterval(-14 * 86_400)
        for old in user.loadLogs ?? [] where old.date < cutoff { ctx.delete(old) }
        try? ctx.save()
    }

    private static func bumpStreak(_ user: UserProfile) -> (before: Int, after: Int) {
        let before = user.currentStreak
        user.streak = Streak.updated(streak: user.streak, lastDay: user.lastPracticeDay, now: .now)
        user.bestStreak = max(user.bestStreak, user.streak)
        user.lastPracticeDay = .now
        return (before, user.streak)
    }

    // MARK: Lessons

    static func record(lesson: Lesson, scores: [Int], openHolds: [Double], _ ctx: ModelContext) -> LessonOutcome {
        let avg = scores.isEmpty ? 0 : scores.reduce(0, +) / scores.count
        let passed = avg >= lesson.passThreshold
        let user = profile(ctx)

        let rec = user.records.first { $0.lessonID == lesson.id }
            ?? { let r = LessonRecord(lessonID: lesson.id); ctx.insert(r); r.owner = user; return r }()
        let isNewBest = avg > rec.bestScore && rec.attempts > 0
        rec.attempts += 1
        rec.lastScore = avg
        rec.bestScore = max(rec.bestScore, avg)
        rec.lastPlayed = .now
        if passed && !rec.passed { rec.passed = true; user.lessonsCompleted += 1 }

        var newPB: Double?
        for h in openHolds { if let pb = logHold(h, source: lesson.items.contains { $0.kind == .maxHold } ? "test" : "lesson", ctx) { newPB = pb } }
        logLoad(lesson.intensity, isLesson: true, ctx)

        let streak = bumpStreak(user)
        let xp = Scoring.xp(forLessonScore: avg, passed: passed)
        let rankBefore = user.rank
        user.xp += xp
        try? ctx.save()
        return LessonOutcome(title: lesson.title, isCheckpoint: lesson.isCheckpoint, average: avg, passed: passed,
                             passThreshold: lesson.passThreshold, xpGained: xp,
                             streakBefore: streak.before, streakAfter: streak.after, isNewBest: isNewBest,
                             longestHold: openHolds.max() ?? 0, newPB: newPB, rankBefore: rankBefore, rankAfter: user.rank)
    }

    // MARK: Free practice

    static func recordPractice(kind: ExerciseKind, title: String, score: Int, intensity: Intensity,
                               openHolds: [Double], _ ctx: ModelContext) -> LessonOutcome {
        let user = profile(ctx)
        var newPB: Double?
        for h in openHolds { if let pb = logHold(h, source: kind == .maxHold ? "test" : "practice", ctx) { newPB = pb } }
        logLoad(intensity, isLesson: false, ctx)
        let streak = bumpStreak(user)
        let xp = Scoring.xp(forPractice: kind, score: score)
        let rankBefore = user.rank
        user.xp += xp
        try? ctx.save()
        return LessonOutcome(title: title, isCheckpoint: false, average: score, passed: true, passThreshold: 0, xpGained: xp,
                             streakBefore: streak.before, streakAfter: streak.after, isNewBest: false,
                             longestHold: openHolds.max() ?? 0, newPB: newPB, rankBefore: rankBefore, rankAfter: user.rank)
    }

    static func resetProgress(_ ctx: ModelContext) {
        let p = profile(ctx)
        for r in p.records { ctx.delete(r) }
        for h in p.holdRecords ?? [] { ctx.delete(h) }
        for l in p.loadLogs ?? [] { ctx.delete(l) }
        p.xp = 0; p.streak = 0; p.bestStreak = 0; p.lastPracticeDay = nil; p.lessonsCompleted = 0; p.themeTierRaw = 0; p.pbSeconds = 0
        try? ctx.save()
    }

    #if DEBUG
    /// `-demoData` launch argument: realistic sample data for screenshots and UI work.
    static func seedDemo(_ ctx: ModelContext) {
        try? ctx.delete(model: UserProfile.self)
        try? ctx.delete(model: LessonRecord.self)
        try? ctx.delete(model: HoldRecord.self)
        try? ctx.delete(model: LoadLog.self)
        let p = UserProfile(name: "Alex")
        p.isActive = true; p.acceptedSafety = true; p.hasOnboarded = true
        ctx.insert(p)
        ctx.insert(UserProfile(name: "Sam"))
        let cal = Calendar.current
        let history: [Double] = [52, 61, 58, 70, 76, 74, 88, 95, 92, 104]
        var best = 0.0
        for (i, s) in history.enumerated() {
            let h = HoldRecord(seconds: s, source: i % 3 == 0 ? "test" : "practice", wasPB: s > best && best > 0,
                               date: cal.date(byAdding: .day, value: -(history.count - i) * 2, to: .now)!)
            best = max(best, s)
            ctx.insert(h); h.owner = p
        }
        p.pbSeconds = best
        for l in Curriculum.allLessons.prefix(14) {
            let r = LessonRecord(lessonID: l.id); r.bestScore = [92, 84, 100, 81, 74][l.id.count % 5]; r.lastScore = r.bestScore
            r.passed = true; r.attempts = 1
            ctx.insert(r); r.owner = p
        }
        if DebugArgs.has("-demoLoad") {
            for (m, i) in [(70.0, Intensity.hard), (40, .moderate), (10, .light)] {
                let l = LoadLog(intensity: i, isLesson: true, date: Date().addingTimeInterval(-m * 60)); ctx.insert(l); l.owner = p
            }
        }
        p.xp = Int(DebugArgs.value("-demoXP") ?? "") ?? 215; p.streak = 5; p.bestStreak = 9; p.lessonsCompleted = 14
        p.themeTierRaw = p.rank.tier.rawValue
        p.lastPracticeDay = cal.date(byAdding: .day, value: -1, to: .now)
        try? ctx.save()
    }
    #endif
}
