import Foundation

/// What happened in one hold.
public struct HoldOutcome: Equatable, Sendable {
    /// Planned length for timed holds (tables), nil for open-ended holds.
    public var planned: Double?
    /// Goal marker for open-ended holds.
    public var target: Double?
    public var held: Double
    /// Timed hold: reached the end without breathing. Open-ended: always true.
    public var completed: Bool

    public init(planned: Double?, target: Double?, held: Double, completed: Bool) {
        self.planned = planned; self.target = target; self.held = held; self.completed = completed
    }
}

/// The result of running a timed session.
public struct SessionResult: Equatable, Sendable {
    public var phasesDone: Int
    public var phasesTotal: Int
    public var holds: [HoldOutcome]
    public var finished: Bool

    public init(phasesDone: Int, phasesTotal: Int, holds: [HoldOutcome], finished: Bool) {
        self.phasesDone = phasesDone; self.phasesTotal = phasesTotal; self.holds = holds; self.finished = finished
    }

    public var longestHold: Double { holds.map(\.held).max() ?? 0 }
    /// Open-ended holds are real attempts and can set a PB. Timed table holds can't (they stop on the clock).
    public var longestOpenHold: Double { holds.filter { $0.planned == nil }.map(\.held).max() ?? 0 }
    public var totalHoldTime: Double { holds.map(\.held).reduce(0, +) }
}

public enum Scoring {
    /// 0–100 for a timed exercise.
    /// `plannedHolds`: how many holds the session had, so quitting a table early doesn't look perfect.
    public static func score(kind: ExerciseKind, result r: SessionResult, pb: Double, plannedHolds: Int) -> Int {
        let s: Double
        switch kind {
        case .staticHold:
            guard let h = r.holds.first else { return 0 }
            let target = max(1, h.target ?? 1)
            s = h.held / target
        case .co2Table, .o2Table:
            let rounds = max(1, plannedHolds, r.holds.count)
            s = r.holds.map { h in min(1, h.held / max(1, h.planned ?? h.held)) }.reduce(0, +) / Double(rounds)
        case .maxHold:
            guard let h = r.holds.first else { return 0 }
            // 90% of your current best counts as a full score: bad days happen.
            s = h.held / max(1, 0.9 * Tables.clampPB(pb))
        default:
            s = r.finished ? 1 : Double(r.phasesDone) / Double(max(1, r.phasesTotal))
        }
        return Int((min(1, max(0, s)) * 100).rounded())
    }

    public static func xp(forLessonScore score: Int, passed: Bool) -> Int {
        passed ? 10 + max(0, min(5, (score - 60) / 8)) : 2
    }

    /// Free practice: smaller rewards so the path stays the main way to climb.
    public static func xp(forPractice kind: ExerciseKind, score: Int) -> Int {
        guard score >= 50 else { return 1 }
        switch kind {
        case .co2Table, .o2Table: return 8
        case .maxHold, .staticHold: return 5
        default: return 3
        }
    }
}

public enum Streak {
    public static func updated(streak: Int, lastDay: Date?, now: Date, calendar: Calendar = .current) -> Int {
        guard let last = lastDay else { return 1 }
        let a = calendar.startOfDay(for: last), b = calendar.startOfDay(for: now)
        let days = calendar.dateComponents([.day], from: a, to: b).day ?? 0
        switch days {
        case ..<1: return max(streak, 1)
        case 1: return streak + 1
        default: return 1
        }
    }

    /// Streak as shown today: still alive if the last practice was today or yesterday.
    public static func current(streak: Int, lastDay: Date?, now: Date, calendar: Calendar = .current) -> Int {
        guard let last = lastDay else { return 0 }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: last),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        return days <= 1 ? streak : 0
    }
}

public enum Format {
    /// 75 → "1:15", 9 → "0:09".
    public static func mmss(_ s: Double) -> String {
        let t = max(0, Int(s.rounded(.down)))
        return String(format: "%d:%02d", t / 60, t % 60)
    }
    /// 4 → "4", 5.5 → "5.5".
    public static func compact(_ s: Double) -> String {
        s == s.rounded() ? String(Int(s)) : String(format: "%.1f", s)
    }
    /// 75 → "1 min 15 s", 40 → "40 s".
    public static func long(_ s: Double) -> String {
        let t = max(0, Int(s.rounded()))
        if t < 60 { return "\(t) s" }
        return t % 60 == 0 ? "\(t / 60) min" : "\(t / 60) min \(t % 60) s"
    }
}
