import DeepCore
import SwiftUI

/// Runs one timed exercise (paced breathing, a table, a hold) full-bleed, then hands back the result.
struct SessionView: View {
    let exercise: Exercise
    let pb: Double
    let onDone: (SessionResult) -> Void

    @State private var runner: SessionRunner
    @State private var reported = false

    init(exercise: Exercise, pb: Double, onDone: @escaping (SessionResult) -> Void) {
        self.exercise = exercise
        self.pb = pb
        self.onDone = onDone
        _runner = State(initialValue: SessionRunner(session: exercise.session ?? TimedSession(phases: [])))
    }

    var body: some View {
        VStack(spacing: 14) {
            header
            Spacer(minLength: 0)
            phaseText
            orb
            rounds
            Spacer(minLength: 0)
            controls
            if exercise.kind.isBreathHold {
                Label("Sitting or lying down · dry land only", systemImage: "exclamationmark.shield.fill")
                    .font(.dp(12, .bold)).foregroundStyle(Color.dpTextFaint)
            }
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.bottom, 10)
        .onDisappear { runner.stop() }
        #if DEBUG
        .onAppear { if DebugArgs.has("-autoStart") { runner.start() } }
        #endif
    }

    private var header: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: exercise.kind.symbol)
                Text(exercise.kind.displayName).textCase(.uppercase).tracking(1)
            }
            .font(.dp(13, .heavy)).foregroundStyle(Color.dpBlueLight)
            Text(exercise.title).font(.dp(22, .heavy)).foregroundStyle(.white).multilineTextAlignment(.center)
        }
        .padding(.top, 6)
    }

    @ViewBuilder private var phaseText: some View {
        VStack(spacing: 6) {
            if runner.finished {
                Text("Done").font(.dp(34, .heavy)).foregroundStyle(.white)
                Text(summary).font(.dp(15, .semibold)).foregroundStyle(Color.dpTextDim)
            } else if !runner.started {
                Text("Ready?").font(.dp(34, .heavy)).foregroundStyle(.white)
                Text(exercise.instructions).font(.dp(15, .semibold)).foregroundStyle(Color.dpTextDim)
            } else if let p = runner.phase {
                Text(p.label).font(.dp(34, .heavy)).foregroundStyle(p.kind == .hold ? Color.dpBlueLight : .white)
                    .contentTransition(.opacity)
                Text(upcomingHint ?? p.hint).font(.dp(15, .semibold)).foregroundStyle(Color.dpTextDim)
            }
        }
        .multilineTextAlignment(.center)
        .frame(minHeight: 96, alignment: .top)
        .animation(.easeInOut(duration: 0.2), value: runner.index)
    }

    /// "Hold in 3…" in the last seconds of a rest.
    private var upcomingHint: String? {
        guard let p = runner.phase, p.kind == .breathe, runner.nextPhase?.kind == .hold else { return nil }
        let left = Int(runner.remaining.rounded(.up))
        return left <= 10 ? "Final breath… hold in \(left)" : nil
    }

    private var orb: some View {
        let p = runner.phase
        let pastTarget = p?.isOpenEnded == true && p?.target.map { runner.elapsed >= $0 } == true
        return ZStack {
            BreathOrb(kind: runner.started && !runner.finished ? p?.kind : nil,
                      progress: runner.started && !runner.finished ? runner.progress : (runner.finished ? 1 : 0),
                      pastTarget: pastTarget)
            VStack(spacing: 2) {
                Text(bigNumber).font(.system(size: 60, weight: .heavy, design: .rounded)).monospacedDigit()
                    .foregroundStyle(.white).contentTransition(.numericText())
                    .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                if let sub = subNumber {
                    Text(sub).font(.dp(14, .heavy)).foregroundStyle(.white.opacity(0.8))
                }
            }
        }
    }

    private var bigNumber: String {
        guard runner.started, !runner.finished, let p = runner.phase else {
            if runner.finished, exercise.kind.isBreathHold { return Format.mmss(runner.result.longestHold) }
            return Format.mmss(exercise.estimatedDuration)
        }
        if p.isOpenEnded { return Format.mmss(runner.elapsed) }
        let left = runner.remaining
        return left >= 60 ? Format.mmss(left.rounded(.up)) : "\(Int(left.rounded(.up)))"
    }

    private var subNumber: String? {
        guard runner.started, !runner.finished, let p = runner.phase else {
            if runner.finished, exercise.kind.isBreathHold { return "longest hold" }
            return runner.finished ? nil : "about"
        }
        if p.isOpenEnded, let t = p.target {
            return runner.elapsed >= t ? "goal reached!" : "goal \(Format.mmss(t))"
        }
        if let c = p.cycle, runner.session.cycleCount > 1, p.round == nil, !exercise.kind.isBreathHold {
            return "breath \(c) of \(runner.session.cycleCount)"
        }
        return nil
    }

    @ViewBuilder private var rounds: some View {
        let total = runner.session.roundCount
        if total > 1 {
            let current = runner.phase?.round ?? (runner.finished ? total + 1 : 1)
            HStack(spacing: 6) {
                ForEach(1...total, id: \.self) { r in
                    let done = r - 1 < runner.holds.count
                    let ok = done && runner.holds[r - 1].completed
                    Capsule()
                        .fill(done ? (ok ? Color.dpBlue : Color.dpOrange) : (r == current ? Color.dpBlueLight.opacity(0.5) : Color.dpCardRaised))
                        .frame(height: 10)
                }
            }
            .frame(maxWidth: 300)
            Text("Round \(min(current, total)) of \(total)" + (runner.phase?.kind == .hold ? " · hold" : ""))
                .font(.dp(13, .heavy)).foregroundStyle(Color.dpTextDim)
        }
    }

    @ViewBuilder private var controls: some View {
        if runner.finished {
            Button("Continue") {
                guard !reported else { return }
                reported = true
                onDone(runner.result)
            }
            .buttonStyle(.chunky)
        } else if !runner.started {
            Button("Start") { runner.start() }.buttonStyle(.chunky)
        } else if runner.isHolding, let p = runner.phase {
            Button(p.isOpenEnded ? "Breathe" : "I had to breathe") { runner.breathe() }
                .buttonStyle(.chunky(p.isOpenEnded ? .primary : .secondary, height: p.isOpenEnded ? 72 : 56))
        } else {
            Button("Finish early") {
                guard !reported else { return }
                reported = true
                runner.stop()
                onDone(runner.result)
            }
            .buttonStyle(.chunky(.secondary))
        }
    }

    private var summary: String {
        let r = runner.result
        switch exercise.kind {
        case .co2Table, .o2Table:
            return "\(r.holds.filter(\.completed).count) of \(runner.session.holdCount) holds completed."
        case .staticHold, .maxHold:
            return "You held for \(Format.long(r.longestHold))."
        default:
            return "\(runner.session.cycleCount) calm breaths. Nice."
        }
    }
}
