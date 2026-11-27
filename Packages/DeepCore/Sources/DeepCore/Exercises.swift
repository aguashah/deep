import Foundation

/// How much a session taxes you. Drives the "you've trained enough today" warnings.
public enum Intensity: Int, Comparable, Sendable, CaseIterable {
    case light, moderate, hard, max

    public static func < (a: Intensity, b: Intensity) -> Bool { a.rawValue < b.rawValue }
    /// Load points for the day's total.
    public var points: Int { [0, 1, 2, 3][rawValue] }
    public var name: String { ["Light", "Moderate", "Hard", "Max effort"][rawValue] }
}

public enum ExerciseKind: String, CaseIterable, Sendable {
    case card, quiz
    case belly, box, relax, fourSevenEight, coherent, recovery
    case staticHold, co2Table, o2Table, maxHold

    public var displayName: String {
        switch self {
        case .card: "Lesson card"
        case .quiz: "Quiz"
        case .belly: "Belly breathing"
        case .box: "Box breathing"
        case .relax: "Long exhale"
        case .fourSevenEight: "4-7-8 breathing"
        case .coherent: "Coherent breathing"
        case .recovery: "Recovery breaths"
        case .staticHold: "Static hold"
        case .co2Table: "CO₂ table"
        case .o2Table: "O₂ table"
        case .maxHold: "Max hold"
        }
    }

    public var symbol: String {
        switch self {
        case .card: "book.fill"
        case .quiz: "questionmark.bubble.fill"
        case .belly: "wind"
        case .box: "square.dashed"
        case .relax: "leaf.fill"
        case .fourSevenEight: "moon.zzz.fill"
        case .coherent: "waveform.path"
        case .recovery: "arrow.counterclockwise"
        case .staticHold: "timer"
        case .co2Table: "tablecells.fill"
        case .o2Table: "bubbles.and.sparkles.fill"
        case .maxHold: "flag.checkered"
        }
    }

    public var isBreathHold: Bool { [.staticHold, .co2Table, .o2Table, .maxHold].contains(self) }
}

// MARK: - Timed sessions

public enum PhaseKind: String, Sendable {
    /// Paced breathing.
    case inhale, holdIn, exhale, holdOut
    /// Free, relaxed breathing between holds (a table's rest).
    case breathe
    /// A breath hold (apnea). The only phase you can end early.
    case hold
}

public struct Phase: Equatable, Sendable {
    public var kind: PhaseKind
    /// Seconds. 0 = open-ended: a hold that lasts until you tap "Breathe".
    public var duration: Double
    public var label: String
    public var hint: String = ""
    /// Table round, 1-based.
    public var round: Int? = nil
    /// Goal marker for open-ended holds.
    public var target: Double? = nil
    /// Paced-breathing cycle, 1-based.
    public var cycle: Int? = nil

    public var isOpenEnded: Bool { duration <= 0 }
}

public struct TimedSession: Equatable, Sendable {
    public var phases: [Phase]

    public init(phases: [Phase]) { self.phases = phases }

    public var holdCount: Int { phases.filter { $0.kind == .hold }.count }
    public var cycleCount: Int { phases.compactMap(\.cycle).max() ?? 0 }
    public var roundCount: Int { phases.compactMap(\.round).max() ?? 0 }
    /// Rough length; open-ended holds count as their target (or 60 s).
    public var estimatedDuration: Double {
        phases.reduce(0) { $0 + ($1.isOpenEnded ? ($1.target ?? 60) : $1.duration) }
    }

    public static func + (a: TimedSession, b: TimedSession) -> TimedSession { TimedSession(phases: a.phases + b.phases) }
}

/// Inhale → hold → exhale → hold, repeated. Zero-length steps are skipped.
public struct BreathPattern: Equatable, Sendable {
    public var inhale: Double
    public var holdIn: Double
    public var exhale: Double
    public var holdOut: Double
    public var cycles: Int

    public init(_ inhale: Double, _ holdIn: Double, _ exhale: Double, _ holdOut: Double, cycles: Int) {
        self.inhale = inhale; self.holdIn = holdIn; self.exhale = exhale; self.holdOut = holdOut; self.cycles = max(1, cycles)
    }

    public var cycleLength: Double { inhale + holdIn + exhale + holdOut }
    public var name: String {
        [inhale, holdIn, exhale, holdOut].filter { $0 > 0 }.map { Format.compact($0) }.joined(separator: "-")
    }

    public func session(inhaleHint: String = "Belly, then ribs, then chest.",
                        exhaleHint: String = "Slow and soft, like fogging a mirror.") -> TimedSession {
        var phases: [Phase] = []
        for c in 1...cycles {
            if inhale > 0 { phases.append(Phase(kind: .inhale, duration: inhale, label: "Breathe in", hint: inhaleHint, cycle: c)) }
            if holdIn > 0 { phases.append(Phase(kind: .holdIn, duration: holdIn, label: "Hold", hint: "Relaxed. Throat open, shoulders down.", cycle: c)) }
            if exhale > 0 { phases.append(Phase(kind: .exhale, duration: exhale, label: "Breathe out", hint: exhaleHint, cycle: c)) }
            if holdOut > 0 { phases.append(Phase(kind: .holdOut, duration: holdOut, label: "Hold empty", hint: "Stay soft. No straining.", cycle: c)) }
        }
        return TimedSession(phases: phases)
    }

    // Presets
    public static let belly = [BreathPattern(4, 0, 6, 0, cycles: 6), BreathPattern(4, 0, 6, 0, cycles: 10), BreathPattern(5, 0, 7, 0, cycles: 10)]
    public static let box = [BreathPattern(4, 4, 4, 4, cycles: 4), BreathPattern(4, 4, 4, 4, cycles: 8),
                             BreathPattern(5, 5, 5, 5, cycles: 8), BreathPattern(6, 6, 6, 6, cycles: 8)]
    public static let relax = [BreathPattern(4, 0, 8, 0, cycles: 6), BreathPattern(4, 0, 8, 0, cycles: 10), BreathPattern(5, 0, 10, 0, cycles: 10)]
    public static let fourSevenEight = [BreathPattern(4, 7, 8, 0, cycles: 4), BreathPattern(4, 7, 8, 0, cycles: 6)]
    public static let coherent = [BreathPattern(5.5, 0, 5.5, 0, cycles: 11), BreathPattern(5.5, 0, 5.5, 0, cycles: 22)]
}

public enum Tables {
    /// Rounds to the nearest 5 s.
    static func round5(_ s: Double) -> Double { (s / 5).rounded() * 5 }

    /// The PB the tables are built from: never below 20 s, never above 10 min.
    public static func clampPB(_ pb: Double) -> Double { min(600, max(20, pb)) }

    /// Three quick "hook" breaths after a hold: sharp in, brief squeeze, let go.
    public static func recoveryBreaths(_ n: Int = 3) -> TimedSession {
        var p: [Phase] = []
        for c in 1...n {
            p.append(Phase(kind: .inhale, duration: 2, label: "Quick breath in", hint: "Fast and full.", cycle: c))
            p.append(Phase(kind: .holdIn, duration: 2, label: "Squeeze", hint: "Hold it with gentle pressure, like a silent 'hook'.", cycle: c))
            p.append(Phase(kind: .exhale, duration: 3, label: "Let it out", hint: "Passive and easy.", cycle: c))
        }
        return TimedSession(phases: p)
    }

    /// Relaxed breathing before a hold, ending on one slow final breath.
    public static func prep(seconds: Double) -> TimedSession {
        let cycles = max(2, Int((seconds / 12).rounded()))
        var s = BreathPattern(4, 0, 8, 0, cycles: cycles).session(exhaleHint: "Long and slow. Let your heart rate drop.")
        s.phases.append(Phase(kind: .inhale, duration: 5, label: "Final breath", hint: "Slow and full, about 90%. Don't force it."))
        return s
    }

    /// CO₂ table: same hold every round, the rest between holds shrinks. Trains tolerance to rising CO₂.
    public static func co2(pb: Double, rounds: Int = 8, holdFraction: Double = 0.5,
                           startRest: Double = 120, endRest: Double = 15) -> TimedSession {
        let pb = clampPB(pb)
        let rounds = max(1, rounds)
        let hold = max(15, round5(pb * holdFraction))
        var phases: [Phase] = []
        for r in 1...rounds {
            let t = rounds == 1 ? 0 : Double(r - 1) / Double(rounds - 1)
            let rest = max(10, round5(startRest + (endRest - startRest) * t))
            phases.append(Phase(kind: .breathe, duration: rest, label: "Breathe", hint: r == 1 ? "Relax. Slow, easy breaths." : "Recovery breaths first, then relax.", round: r))
            phases.append(Phase(kind: .hold, duration: hold, label: "Hold", hint: "Stay loose. Contractions are normal.", round: r))
        }
        return TimedSession(phases: phases) + recoveryBreaths()
    }

    /// O₂ table: same rest every round, the holds grow. Trains tolerance to low oxygen. Tops out at `toFraction` of your PB.
    public static func o2(pb: Double, rounds: Int = 8, fromFraction: Double = 0.4, toFraction: Double = 0.8,
                          rest: Double = 120) -> TimedSession {
        let pb = clampPB(pb)
        let rounds = max(1, rounds)
        let top = min(0.8, toFraction)
        var phases: [Phase] = []
        for r in 1...rounds {
            let t = rounds == 1 ? 1 : Double(r - 1) / Double(rounds - 1)
            let hold = max(10, round5(pb * (fromFraction + (top - fromFraction) * t)))
            phases.append(Phase(kind: .breathe, duration: rest, label: "Breathe", hint: r == 1 ? "Relax. Slow, easy breaths." : "Recovery breaths first, then relax.", round: r))
            phases.append(Phase(kind: .hold, duration: hold, label: "Hold", hint: "Calm. Let the time pass.", round: r))
        }
        return TimedSession(phases: phases) + recoveryBreaths()
    }

    /// Prep, then one open-ended hold with a goal marker, then recovery.
    public static func staticHold(target: Double, prepSeconds: Double = 60) -> TimedSession {
        var s = prep(seconds: prepSeconds)
        s.phases.append(Phase(kind: .hold, duration: 0, label: "Hold", hint: "Tap Breathe whenever you need to. The goal is a guide, not a rule.", target: target))
        return s + recoveryBreaths()
    }

    /// Personal-best attempt: longer prep, open-ended hold.
    public static func maxHold(pb: Double?, prepSeconds: Double = 120) -> TimedSession {
        var s = prep(seconds: prepSeconds)
        s.phases.append(Phase(kind: .hold, duration: 0, label: "Max hold", hint: "Relax every muscle. Tap Breathe the moment you want to stop.", target: pb))
        return s + recoveryBreaths()
    }
}

// MARK: - Exercises

public struct ExerciseRef: Equatable, Sendable {
    public let kind: ExerciseKind
    public var variant: Int = 0
    public var key: String = ""

    public init(_ kind: ExerciseKind, _ variant: Int = 0, key: String = "") {
        self.kind = kind; self.variant = variant; self.key = key
    }

    public static func card(_ id: String) -> ExerciseRef { .init(.card, key: id) }
    public static func quiz(_ id: String) -> ExerciseRef { .init(.quiz, key: id) }
    public static func belly(_ v: Int = 0) -> ExerciseRef { .init(.belly, v) }
    public static func box(_ v: Int = 0) -> ExerciseRef { .init(.box, v) }
    public static func relax(_ v: Int = 0) -> ExerciseRef { .init(.relax, v) }
    public static func fourSevenEight(_ v: Int = 0) -> ExerciseRef { .init(.fourSevenEight, v) }
    public static func coherent(_ v: Int = 0) -> ExerciseRef { .init(.coherent, v) }
    public static var recovery: ExerciseRef { .init(.recovery) }
    /// A hold aiming for `percent` of your PB.
    public static func hold(_ percent: Int) -> ExerciseRef { .init(.staticHold, percent) }
    /// 0 mini (4 rounds) · 1 (6) · 2 full (8) · 3 full, longer holds.
    public static func co2(_ v: Int) -> ExerciseRef { .init(.co2Table, v) }
    /// 0 mini (4 rounds, to 60%) · 1 (6, to 70%) · 2 full (8, to 80%).
    public static func o2(_ v: Int) -> ExerciseRef { .init(.o2Table, v) }
    public static var maxHold: ExerciseRef { .init(.maxHold) }

    public var intensity: Intensity {
        switch kind {
        case .card, .quiz, .belly, .box, .relax, .fourSevenEight, .coherent, .recovery: .light
        case .staticHold: variant >= 60 ? .moderate : .light
        case .co2Table, .o2Table: variant == 0 ? .moderate : .hard
        case .maxHold: .max
        }
    }
}

public struct Exercise: Identifiable, Sendable {
    public enum Content: Sendable {
        case card(Tip)
        case quiz(QuizQuestion)
        case timed(TimedSession)
    }

    public let id = UUID()
    public let kind: ExerciseKind
    public let title: String
    public let instructions: String
    public let content: Content
    public let intensity: Intensity

    public init(kind: ExerciseKind, title: String, instructions: String, content: Content, intensity: Intensity) {
        self.kind = kind; self.title = title; self.instructions = instructions; self.content = content; self.intensity = intensity
    }

    public var session: TimedSession? { if case .timed(let s) = content { s } else { nil } }
    public var estimatedDuration: Double {
        switch content {
        case .card: 30
        case .quiz: 20
        case .timed(let s): s.estimatedDuration
        }
    }
}

public enum ExerciseFactory {
    /// Builds a playable exercise, scaled to your personal best (`pb`, seconds).
    public static func make(_ ref: ExerciseRef, pb: Double) -> Exercise {
        let pb = Tables.clampPB(pb)
        func pattern(_ list: [BreathPattern]) -> BreathPattern { list[min(max(ref.variant, 0), list.count - 1)] }
        func paced(_ p: BreathPattern, _ text: String) -> Exercise {
            Exercise(kind: ref.kind, title: "\(ref.kind.displayName) · \(p.name)", instructions: text,
                     content: .timed(p.session()), intensity: ref.intensity)
        }
        switch ref.kind {
        case .card:
            let tip = Content.tip(ref.key) ?? Content.tips[0]
            return Exercise(kind: .card, title: tip.title, instructions: tip.summary, content: .card(tip), intensity: .light)
        case .quiz:
            let q = Content.quiz(ref.key) ?? Content.quizzes[0]
            return Exercise(kind: .quiz, title: "Quick quiz", instructions: q.prompt, content: .quiz(q), intensity: .light)
        case .belly:
            return paced(pattern(BreathPattern.belly), "Hand on your belly. Let it rise first as you breathe in, then your ribs.")
        case .box:
            return paced(pattern(BreathPattern.box), "Four equal sides: in, hold, out, hold. Smooth corners.")
        case .relax:
            return paced(pattern(BreathPattern.relax), "Breathe out twice as long as you breathe in. This slows your heart.")
        case .fourSevenEight:
            return paced(pattern(BreathPattern.fourSevenEight), "In through the nose for 4, hold for 7, out through the mouth for 8.")
        case .coherent:
            return paced(pattern(BreathPattern.coherent), "About five and a half breaths a minute. Smooth, no pauses.")
        case .recovery:
            return Exercise(kind: .recovery, title: "Recovery breaths", instructions: "The breaths divers take after every hold. Quick in, squeeze, let go.",
                            content: .timed(Tables.recoveryBreaths(4)), intensity: .light)
        case .staticHold:
            let pct = min(max(ref.variant, 20), 90)
            let target = max(10, Tables.round5(pb * Double(pct) / 100))
            return Exercise(kind: .staticHold, title: "Hold for \(Format.mmss(target))",
                            instructions: "Relax for a minute, take a final breath and hold. About \(pct)% of your best.",
                            content: .timed(Tables.staticHold(target: target)), intensity: ref.intensity)
        case .co2Table:
            let (rounds, frac): (Int, Double) = [(4, 0.45), (6, 0.5), (8, 0.5), (8, 0.55)][min(max(ref.variant, 0), 3)]
            let s = ref.variant == 0 ? Tables.co2(pb: pb, rounds: rounds, holdFraction: frac, startRest: 90, endRest: 45)
                                     : Tables.co2(pb: pb, rounds: rounds, holdFraction: frac)
            return Exercise(kind: .co2Table, title: "CO₂ table · \(rounds) rounds",
                            instructions: "Every hold is the same length, but the rests get shorter. It gets uncomfortable on purpose.",
                            content: .timed(s), intensity: ref.intensity)
        case .o2Table:
            let (rounds, top): (Int, Double) = [(4, 0.6), (6, 0.7), (8, 0.8)][min(max(ref.variant, 0), 2)]
            return Exercise(kind: .o2Table, title: "O₂ table · \(rounds) rounds",
                            instructions: "Rests stay at 2 minutes, the holds grow. Stay calm and let the time pass.",
                            content: .timed(Tables.o2(pb: pb, rounds: rounds, toFraction: top)), intensity: ref.intensity)
        case .maxHold:
            return Exercise(kind: .maxHold, title: "Personal best attempt",
                            instructions: "Two minutes of calm breathing, one final breath, then hold as long as feels right. Never push through dizziness.",
                            content: .timed(Tables.maxHold(pb: pb)), intensity: .max)
        }
    }
}
