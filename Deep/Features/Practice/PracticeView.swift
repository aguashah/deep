import DeepCore
import SwiftData
import SwiftUI

/// Free-range practice: any exercise, any time, with your own settings.
struct PracticeView: View {
    @Query private var profiles: [UserProfile]
    private var user: UserProfile? { profiles.first(where: \.isActive) ?? profiles.first }

    @State private var configuring: ExerciseKind?
    @State private var running: PracticeRun?
    @State private var pendingWarning: (LoadWarning, PracticeRun)?
    @State private var deckLesson: Lesson?
    @State private var pendingDeck: (LoadWarning, Lesson)?

    private let breathing: [ExerciseKind] = [.box, .belly, .relax, .fourSevenEight, .coherent, .recovery]
    private let holds: [ExerciseKind] = [.co2Table, .o2Table, .staticHold, .maxHold]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Free practice").font(.dp(32, .heavy)).foregroundStyle(.white)
                    Text("Train anything, any time. Tables and holds are built from your best: \(Format.mmss(user?.trainingPB ?? UserProfile.defaultPB))\(user?.hasPB == true ? "" : " (estimate)").")
                        .font(.dp(15, .semibold)).foregroundStyle(Color.dpTextDim)
                    if let u = user, !u.deck.isEmpty {
                        DeckCard(count: u.deck.count) { openDeck(u) }.rise(0.03)
                    }
                    if let u = user { LoadCard(events: u.loadEvents, compact: true).rise(0.05) }
                    SectionTitle(text: "Breath holds").padding(.top, 4)
                    grid(holds)
                    SectionTitle(text: "Breathing").padding(.top, 4)
                    grid(breathing)
                    Label("Every hold: sitting or lying down, on dry land, never alone in water.", systemImage: "exclamationmark.shield.fill")
                        .font(.dp(13, .bold)).foregroundStyle(Color.dpOrange).padding(.top, 6)
                }
                .padding(.horizontal, Metrics.gutter)
                .padding(.vertical, 12)
            }
            .screenBackground()
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $configuring) { kind in
            PracticeConfigSheet(kind: kind, pb: user?.trainingPB ?? UserProfile.defaultPB) { run in
                configuring = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { start(run) }
            }
            .presentationDetents([.medium, .large])
            .presentationBackground(Color.dpBackground)
        }
        .sheet(isPresented: Binding(get: { pendingWarning != nil }, set: { if !$0 { pendingWarning = nil } })) {
            if let (w, run) = pendingWarning {
                LoadWarningView(warning: w, onRest: { pendingWarning = nil }) {
                    pendingWarning = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { running = run }
                }
            }
        }
        .sheet(isPresented: Binding(get: { pendingDeck != nil }, set: { if !$0 { pendingDeck = nil } })) {
            if let (w, l) = pendingDeck {
                LoadWarningView(warning: w, onRest: { pendingDeck = nil }) {
                    pendingDeck = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { deckLesson = l }
                }
            }
        }
        .fullScreenCover(item: $deckLesson) { lesson in
            LessonPlayerView(lesson: lesson, pb: user?.trainingPB ?? UserProfile.defaultPB)
        }
        .fullScreenCover(item: $running) { run in
            PracticeSessionView(run: run, pb: user?.trainingPB ?? UserProfile.defaultPB)
        }
    }

    private func openDeck(_ u: UserProfile) {
        guard let l = PracticeDeck.review(u.deck.compactMap(\.ref)) else { return }
        if let w = TrainingLoad.warningBeforeStarting(l.intensity, events: u.loadEvents, now: .now), !l.isTheory {
            pendingDeck = (w, l)
        } else {
            deckLesson = l
        }
    }

    private func start(_ run: PracticeRun) {
        if let u = user, let w = TrainingLoad.warningBeforeStarting(run.exercise.intensity, events: u.loadEvents, now: .now) {
            pendingWarning = (w, run)
        } else {
            running = run
        }
    }

    private func grid(_ kinds: [ExerciseKind]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(Array(kinds.enumerated()), id: \.element) { i, k in
                Button { configuring = k; Haptics.tap(); SFX.play(.tap) } label: { tile(k) }.buttonStyle(.plain)
                    .rise(index: i, base: 0.05)
            }
        }
    }

    private func tile(_ k: ExerciseKind) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: k.symbol).font(.dp(22, .heavy)).foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(k == .maxHold ? Color.dpGold : Color.dpBlue))
            Text(k.displayName).font(.dp(16, .heavy)).foregroundStyle(.white)
            Text(blurb(k)).font(.dp(12, .semibold)).foregroundStyle(Color.dpTextDim)
                .lineLimit(2, reservesSpace: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.dpStroke).offset(y: 4)
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.dpCard)
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.dpStroke, lineWidth: 1.5))
            }
        )
        .padding(.bottom, 4)
    }

    private func blurb(_ k: ExerciseKind) -> String {
        switch k {
        case .co2Table: "Same holds, shorter rests."
        case .o2Table: "Same rests, longer holds."
        case .staticHold: "One hold with your own goal."
        case .maxHold: "Personal-best attempt."
        case .box: "In, hold, out, hold."
        case .belly: "Slow diaphragm breaths."
        case .relax: "Exhale twice as long."
        case .fourSevenEight: "Wind down, sleep better."
        case .coherent: "5.5 breaths a minute."
        case .recovery: "Post-hold hook breaths."
        default: ""
        }
    }
}

extension ExerciseKind: @retroactive Identifiable {
    public var id: String { rawValue }
}

struct PracticeRun: Identifiable {
    let id = UUID()
    let exercise: Exercise
}

/// Settings for one practice session. Everything has a sensible default, so Start works right away.
struct PracticeConfigSheet: View {
    let kind: ExerciseKind
    let pb: Double
    let onStart: (PracticeRun) -> Void

    @State private var side: Double = 4
    @State private var minutes: Double = 3
    @State private var rounds: Double = 8
    @State private var percent: Double = 50
    @State private var targetSeconds: Double = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Image(systemName: kind.symbol).font(.dp(22, .heavy)).foregroundStyle(.white)
                        .frame(width: 48, height: 48).background(Circle().fill(Color.dpBlue))
                    Text(kind.displayName).font(.dp(26, .heavy)).foregroundStyle(.white)
                }
                .padding(.top, 24)
                Text(explainer).font(.dp(15, .semibold)).foregroundStyle(Color.dpTextDim).fixedSize(horizontal: false, vertical: true)
                controls
                Card(fill: .dpBlueDeep) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Session").font(.dp(12, .heavy)).textCase(.uppercase).tracking(1).foregroundStyle(Color.dpBlueLight)
                        Text(preview).font(.dp(16, .bold)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                        Text("About \(Format.long(exercise.estimatedDuration.rounded()))").font(.dp(13, .semibold)).foregroundStyle(Color.dpTextDim)
                    }
                }
                Button("Start") { onStart(PracticeRun(exercise: exercise)) }.buttonStyle(.chunky)
            }
            .padding(.horizontal, Metrics.gutter).padding(.bottom, 20)
        }
        .onAppear { if targetSeconds == 0 { targetSeconds = max(15, (pb * 0.6 / 5).rounded() * 5) } }
    }

    @ViewBuilder private var controls: some View {
        switch kind {
        case .box:
            stepper("Seconds per side", value: $side, range: 3...10, step: 1, label: "\(Int(side)) s")
            stepper("Length", value: $minutes, range: 1...15, step: 1, label: "\(Int(minutes)) min")
        case .belly, .relax, .coherent, .fourSevenEight:
            stepper("Length", value: $minutes, range: 1...20, step: 1, label: "\(Int(minutes)) min")
        case .co2Table:
            stepper("Rounds", value: $rounds, range: 2...10, step: 1, label: "\(Int(rounds))")
            stepper("Hold length", value: $percent, range: 30...65, step: 5, label: "\(Int(percent))% · \(Format.mmss(max(15, (pb * percent / 100 / 5).rounded() * 5)))")
        case .o2Table:
            stepper("Rounds", value: $rounds, range: 2...10, step: 1, label: "\(Int(rounds))")
            stepper("Longest hold", value: $percent, range: 50...80, step: 5, label: "\(Int(percent))% · \(Format.mmss(max(10, (pb * percent / 100 / 5).rounded() * 5)))")
        case .staticHold:
            stepper("Goal", value: $targetSeconds, range: 10...600, step: 5, label: Format.mmss(targetSeconds))
        default:
            EmptyView()
        }
    }

    private func stepper(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double, label: String) -> some View {
        HStack {
            Text(title).font(.dp(16, .bold)).foregroundStyle(.white)
            Spacer()
            Button { value.wrappedValue = max(range.lowerBound, value.wrappedValue - step); Haptics.tick() } label: {
                Image(systemName: "minus").frame(width: 40, height: 40).background(Circle().fill(Color.dpCardRaised))
            }
            Text(label).font(.dp(16, .heavy)).foregroundStyle(Color.dpBlueLight).frame(minWidth: 96).monospacedDigit()
            Button { value.wrappedValue = min(range.upperBound, value.wrappedValue + step); Haptics.tick() } label: {
                Image(systemName: "plus").frame(width: 40, height: 40).background(Circle().fill(Color.dpCardRaised))
            }
        }
        .font(.dp(16, .heavy)).foregroundStyle(.white)
        .buttonStyle(.plain)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.dpCard))
    }

    private var explainer: String {
        switch kind {
        case .co2Table: "Holds stay the same while the rests shrink from 2:00 to 0:15. Trains you to stay calm as CO₂ builds."
        case .o2Table: "Two-minute rests while the holds grow from 40% of your best. Trains you to cope with less oxygen."
        case .staticHold: "A minute of calm breathing, a final breath, then hold. The goal is a guide: tap Breathe whenever you want."
        case .maxHold: "Two minutes of calm breathing, then your longest relaxed hold. At most once a day. Stop at any warning sign."
        default: ExerciseFactory.make(.init(kind), pb: pb).instructions
        }
    }

    private func pattern() -> BreathPattern {
        let base: BreathPattern = switch kind {
        case .box: BreathPattern(side, side, side, side, cycles: 1)
        case .belly: BreathPattern(4, 0, 6, 0, cycles: 1)
        case .relax: BreathPattern(4, 0, 8, 0, cycles: 1)
        case .fourSevenEight: BreathPattern(4, 7, 8, 0, cycles: 1)
        default: BreathPattern(5.5, 0, 5.5, 0, cycles: 1)
        }
        var p = base
        p.cycles = max(1, Int((minutes * 60 / base.cycleLength).rounded()))
        return p
    }

    var exercise: Exercise {
        switch kind {
        case .box, .belly, .relax, .fourSevenEight, .coherent:
            let p = pattern()
            return Exercise(kind: kind, title: "\(kind.displayName) · \(p.name)", instructions: ExerciseFactory.make(.init(kind), pb: pb).instructions,
                            content: .timed(p.session()), intensity: .light)
        case .co2Table:
            let n = Int(rounds)
            return Exercise(kind: kind, title: "CO₂ table · \(n) rounds", instructions: "Same holds, shrinking rests. Stay loose.",
                            content: .timed(Tables.co2(pb: pb, rounds: n, holdFraction: percent / 100)), intensity: n <= 4 ? .moderate : .hard)
        case .o2Table:
            let n = Int(rounds)
            return Exercise(kind: kind, title: "O₂ table · \(n) rounds", instructions: "Same rests, growing holds. Let the time pass.",
                            content: .timed(Tables.o2(pb: pb, rounds: n, toFraction: percent / 100)), intensity: n <= 4 ? .moderate : .hard)
        case .staticHold:
            return Exercise(kind: kind, title: "Hold for \(Format.mmss(targetSeconds))", instructions: "Relax, final breath, hold.",
                            content: .timed(Tables.staticHold(target: targetSeconds)), intensity: targetSeconds >= pb * 0.6 ? .moderate : .light)
        default:
            return ExerciseFactory.make(.init(kind), pb: pb)
        }
    }

    private var preview: String {
        guard let s = exercise.session else { return "" }
        switch kind {
        case .co2Table, .o2Table:
            let holds = s.phases.filter { $0.kind == .hold }.map { Format.mmss($0.duration) }
            let rests = s.phases.filter { $0.kind == .breathe }.map { Format.mmss($0.duration) }
            return "Holds: \(holds.joined(separator: " · "))\nRests: \(rests.joined(separator: " · "))"
        case .staticHold: return "1 min calm breathing, then hold for \(Format.mmss(targetSeconds))."
        case .maxHold: return "2 min calm breathing, then hold as long as feels right."
        case .recovery: return "4 recovery breaths."
        default: return "\(s.cycleCount) breaths of \(pattern().name)"
        }
    }
}

/// Runs a practice exercise full screen, then shows the result.
struct PracticeSessionView: View {
    let run: PracticeRun
    let pb: Double
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @State private var outcome: LessonOutcome?
    @State private var confirmQuit = false
    @State private var musicToken: UUID?

    var body: some View {
        VStack(spacing: 0) {
            if let outcome {
                CelebrationView(outcome: outcome, onContinue: { dismiss() }, isPractice: true)
            } else {
                HStack {
                    Button { confirmQuit = true } label: {
                        Image(systemName: "xmark").font(.dp(20, .heavy)).foregroundStyle(Color.dpTextDim).frame(width: 36, height: 36)
                    }
                    Spacer()
                }
                .padding(.horizontal, Metrics.gutter).padding(.vertical, 10)
                SessionView(exercise: run.exercise, pb: pb) { result in
                    let score = Scoring.score(kind: run.exercise.kind, result: result, pb: pb, plannedHolds: run.exercise.session?.holdCount ?? 0)
                    outcome = ProgressStore.recordPractice(kind: run.exercise.kind, title: run.exercise.title, score: score,
                                                           intensity: run.exercise.intensity,
                                                           openHolds: result.holds.filter { $0.planned == nil }.map(\.held), ctx)
                }
            }
        }
        .screenBackground()
        .onAppear { if musicToken == nil { musicToken = Music.shared.enter(.lesson) } }
        .onDisappear { ProgressStore.syncTheme(ctx); Music.shared.leave(musicToken); musicToken = nil }
        .confirmationDialog("Stop this session?", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Stop", role: .destructive) { dismiss() }
            Button("Keep going", role: .cancel) {}
        }
    }
}
