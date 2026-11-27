import DeepCore
import Foundation
import Observation
import UIKit

/// Plays a TimedSession phase by phase on a wall clock, with haptic and sound cues.
@Observable
@MainActor
final class SessionRunner {
    let session: TimedSession
    private(set) var index = 0
    private(set) var phaseStart = Date()
    private(set) var now = Date()
    private(set) var started = false
    private(set) var finished = false
    private(set) var holds: [HoldOutcome] = []
    @ObservationIgnored private var lastSecond = -1
    @ObservationIgnored private var loop: Task<Void, Never>?
    /// Debug builds: `-fast` runs the clock 10× so sessions can be checked quickly.
    @ObservationIgnored let speed: Double

    init(session: TimedSession) {
        self.session = session
        #if DEBUG
        speed = DebugArgs.has("-fast") ? 10 : 1
        #else
        speed = 1
        #endif
    }

    var phase: Phase? { session.phases.indices.contains(index) ? session.phases[index] : nil }
    var nextPhase: Phase? { session.phases.indices.contains(index + 1) ? session.phases[index + 1] : nil }
    var elapsed: Double { started && !finished ? max(0, now.timeIntervalSince(phaseStart) * speed) : 0 }
    var remaining: Double { phase.map { max(0, $0.duration - elapsed) } ?? 0 }
    /// 0…1 through the current phase. Open-ended holds: progress to the target.
    var progress: Double {
        guard let p = phase else { return 1 }
        if p.isOpenEnded { return p.target.map { min(1, elapsed / max(1, $0)) } ?? 0 }
        return min(1, elapsed / max(0.01, p.duration))
    }
    var isHolding: Bool { started && !finished && phase?.kind == .hold }

    var result: SessionResult {
        SessionResult(phasesDone: min(index, session.phases.count), phasesTotal: session.phases.count, holds: holds, finished: finished)
    }

    func start() {
        guard !started else { return }
        Cues.prepare()
        started = true
        phaseStart = .now
        now = phaseStart
        UIApplication.shared.isIdleTimerDisabled = true
        cue(phase)
        loop = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self, !self.finished else { return }
                self.tick()
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    /// Tap during a hold: "I'm breathing now".
    func breathe() {
        guard isHolding else { return }
        now = .now
        advance(early: true)
    }

    /// Leaves the session (quit). Doesn't count as finished.
    func stop() {
        loop?.cancel()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func tick() {
        now = .now
        guard let p = phase else { return }
        let sec = Int(elapsed)
        if sec != lastSecond {
            lastSecond = sec
            secondCue(p, sec)
        }
        if !p.isOpenEnded && elapsed >= p.duration { advance(early: false) }
    }

    private func secondCue(_ p: Phase, _ sec: Int) {
        // 3-2-1 before every hold.
        if p.kind != .hold, nextPhase?.kind == .hold, p.duration >= 5 {
            let left = Int((p.duration - elapsed).rounded(.up))
            if (1...3).contains(left) { Haptics.tick(); Cues.play(.tick) }
        }
        // A soft pulse every 30 s of holding, so you can keep your eyes closed.
        if p.kind == .hold, sec > 0, sec % 30 == 0 { Haptics.gentle() }
        // Open-ended hold passing its goal.
        if p.kind == .hold, p.isOpenEnded, let t = p.target, sec == Int(t), sec > 0 { Haptics.success() }
    }

    private func advance(early: Bool) {
        guard let p = phase else { return }
        if p.kind == .hold {
            let held = p.isOpenEnded ? elapsed : min(elapsed, p.duration)
            holds.append(HoldOutcome(planned: p.isOpenEnded ? nil : p.duration, target: p.target, held: held,
                                     completed: p.isOpenEnded || !early))
        }
        index += 1
        phaseStart = .now
        now = phaseStart
        lastSecond = -1
        if index >= session.phases.count {
            finished = true
            loop?.cancel()
            UIApplication.shared.isIdleTimerDisabled = false
            Haptics.success()
            Cues.play(.done)
        } else {
            cue(phase)
        }
    }

    private func cue(_ p: Phase?) {
        guard let p else { return }
        switch p.kind {
        case .inhale: Haptics.gentle(); Cues.play(.inhale)
        case .exhale: Haptics.gentle(); Cues.play(.exhale)
        case .holdIn, .holdOut: Haptics.tick()
        case .breathe: Haptics.success(); Cues.play(.breathe)
        case .hold: Haptics.strong(); Cues.play(.hold)
        }
    }
}
