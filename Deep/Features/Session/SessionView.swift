import DeepCore
import SwiftUI

/// Runs one timed exercise (paced breathing, a table, a hold) full-bleed, then hands back the result.
struct SessionView: View {
    let exercise: Exercise
    let pb: Double
    let onDone: (SessionResult) -> Void

    @State private var runner: SessionRunner
    @State private var reported = false
    @State private var musicToken: UUID?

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
            readout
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
        .onDisappear { runner.stop(); Music.shared.leave(musicToken); musicToken = nil }
        .onChange(of: runner.started) { _, started in
            if started && musicToken == nil { musicToken = Music.shared.enter(.session) }
        }
        .onChange(of: runner.finished) { _, done in
            if done { Music.shared.leave(musicToken); musicToken = nil }
        }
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
                Text(p.label).font(.dp(34, .heavy)).foregroundStyle(.white)
                    .id("label-\(runner.index)")
                    .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 8)), removal: .opacity))
                Text(upcomingHint ?? p.hint).font(.dp(15, .semibold)).foregroundStyle(Color.dpTextDim)
            }
        }
        .multilineTextAlignment(.center)
        .frame(minHeight: 96, alignment: .top)
        .animation(.easeInOut(duration: 0.4), value: runner.index)
    }

    /// "Hold in 3…" in the last seconds of a rest.
    private var upcomingHint: String? {
        guard let p = runner.phase, p.kind == .breathe, runner.nextPhase?.kind == .hold else { return nil }
        let left = Int(runner.remaining.rounded(.up))
        return left <= 10 ? "Final breath… hold in \(left)" : nil
    }

    private var orb: some View {
        BreathOrb(kind: runner.started && !runner.finished ? runner.phase?.kind : nil,
                  progress: runner.started && !runner.finished ? runner.progress : 0)
            .frame(height: 300)
            .rise(0.1)
    }

    /// One quiet line under the orb: only what you need right now.
    @ViewBuilder private var readout: some View {
        Group {
            if !runner.started {
                Text("About \(Format.long(exercise.estimatedDuration.rounded()))").font(.dp(15, .bold)).foregroundStyle(Color.dpTextDim)
            } else if runner.finished {
                if exercise.kind.isBreathHold {
                    Text("Longest hold \(Format.mmss(runner.result.longestHold))").font(.dp(17, .heavy)).foregroundStyle(Color.dpBlueLight)
                }
            } else if let p = runner.phase {
                switch p.kind {
                case .hold where p.isOpenEnded:
                    VStack(spacing: 2) {
                        Text(Format.mmss(runner.elapsed)).font(.system(size: 34, weight: .heavy, design: .rounded))
                            .monospacedDigit().foregroundStyle(.white).contentTransition(.numericText())
                        if let t = p.target {
                            Text(runner.elapsed >= t ? "Goal reached" : "Goal \(Format.mmss(t))")
                                .font(.dp(13, .bold)).foregroundStyle(Color.dpTextDim)
                        }
                    }
                case .hold:
                    Text(Format.mmss(runner.remaining.rounded(.up))).font(.system(size: 30, weight: .heavy, design: .rounded))
                        .monospacedDigit().foregroundStyle(.white).contentTransition(.numericText())
                case .breathe:
                    Text(runner.nextPhase?.kind == .hold ? "Hold in \(Format.mmss(runner.remaining.rounded(.up)))" : Format.mmss(runner.remaining.rounded(.up)))
                        .font(.dp(17, .heavy)).monospacedDigit().foregroundStyle(Color.dpTextDim).contentTransition(.numericText())
                default:
                    if let c = p.cycle, runner.session.cycleCount > 1, !exercise.kind.isBreathHold {
                        Text("\(c) of \(runner.session.cycleCount)").font(.dp(14, .bold)).foregroundStyle(Color.dpTextFaint)
                            .contentTransition(.numericText())
                    }
                }
            }
        }
        .frame(height: 56)
        .animation(.snappy, value: runner.elapsed.rounded(.down))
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
                        .fill(Color.dpBlue.opacity(done ? (ok ? 1 : 0.45) : (r == current ? 0.3 : 0.12)))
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
