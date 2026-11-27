import DeepCore
import SwiftData
import SwiftUI

/// The vertical lesson path, Duolingo style.
struct PathView: View {
    @Environment(\.modelContext) private var ctx
    @Query private var profiles: [UserProfile]
    private var user: UserProfile? { profiles.first(where: \.isActive) ?? profiles.first }
    private var records: [LessonRecord] { user?.records ?? [] }

    @State private var playing: Lesson?
    @State private var pendingWarning: (LoadWarning, Lesson)?
    @State private var showBaseline = false

    private var passed: Set<String> { Set(records.filter(\.passed).map(\.lessonID)) }
    private var currentLessonID: String? {
        Curriculum.allLessons.first { !passed.contains($0.id) && Curriculum.isUnlocked($0.id, passed: passed) }?.id
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 22) {
                    if let u = user, !u.hasPB { baselineBanner.rise(0.05) }
                    if let u = user, !u.deck.isEmpty { DeckCard(count: u.deck.count) { openDeck(u) }.rise(0.08) }
                    if let u = user { LoadCard(events: u.loadEvents, compact: true).rise(0.1) }
                    ForEach(Curriculum.units) { unit in unitSection(unit) }
                    Text("More of the deep coming soon").font(.dp(14, .bold)).foregroundStyle(Color.dpTextFaint)
                        .padding(.vertical, 30)
                }
                .padding(.horizontal, Metrics.gutter)
                .padding(.top, 8)
            }
            .safeAreaInset(edge: .top) { topBar(user) }
            .onAppear {
                #if DEBUG
                if let id = DebugArgs.value("-openLesson"), playing == nil { playing = Curriculum.lesson(id: id) }
                #endif
                if let id = currentLessonID {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        withAnimation { proxy.scrollTo(id, anchor: .center) }
                    }
                }
            }
        }
        .screenBackground()
        .fullScreenCover(item: $playing) { lesson in
            LessonPlayerView(lesson: lesson, pb: user?.trainingPB ?? UserProfile.defaultPB)
        }
        .fullScreenCover(isPresented: $showBaseline) {
            BaselineView { showBaseline = false }
        }
        .sheet(isPresented: Binding(get: { pendingWarning != nil }, set: { if !$0 { pendingWarning = nil } })) {
            if let (w, lesson) = pendingWarning {
                LoadWarningView(warning: w, onRest: { pendingWarning = nil }) {
                    pendingWarning = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { playing = lesson }
                }
            }
        }
    }

    private func openDeck(_ u: UserProfile) {
        if let l = PracticeDeck.review(u.deck.compactMap(\.ref)) { open(l) }
    }

    private func open(_ lesson: Lesson) {
        // Reading-only lessons never tax the body, so they skip the training-load warnings.
        if !lesson.isTheory, let u = user, let w = TrainingLoad.warningBeforeStarting(lesson.intensity, events: u.loadEvents, now: .now) {
            pendingWarning = (w, lesson)
        } else {
            playing = lesson
        }
    }

    private func topBar(_ p: UserProfile?) -> some View {
        HStack(spacing: 14) {
            if let p { ProfileButton(profile: p) }
            if let p { RankChip(rank: p.rank) }
            Spacer()
            StatBadge(icon: "flame.fill", value: "\(p?.currentStreak ?? 0)",
                      color: (p?.practisedToday ?? false) ? .dpOrange : .dpTextFaint)
            StatBadge(icon: "star.fill", value: "\(p?.xp ?? 0)", color: .dpGold, unit: "XP")
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.vertical, 10)
        .background(Color.dpBackground.ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) { Rectangle().fill(Color.dpStroke).frame(height: 1) }
    }

    private var baselineBanner: some View {
        Card(fill: .dpBlueDeep) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Measure your breath hold").font(.dp(20, .heavy)).foregroundStyle(.white)
                Text("A one-time relaxed hold sets your baseline, so every table fits you. Until then we assume 45 seconds.")
                    .font(.dp(15, .semibold)).foregroundStyle(Color.dpTextDim)
                Button("Test my hold") { showBaseline = true }.buttonStyle(.chunky(.primary, height: 48))
            }
        }
    }

    private func unitSection(_ unit: LessonUnit) -> some View {
        let unlocked = unit.lessons.contains { Curriculum.isUnlocked($0.id, passed: passed) }
        return VStack(spacing: 26) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Unit \(unit.id)").font(.dp(13, .heavy)).textCase(.uppercase).tracking(1.2)
                        .foregroundStyle(.white.opacity(0.75))
                    Text(unit.title).font(.dp(24, .heavy)).foregroundStyle(.white)
                    Text(unit.subtitle).font(.dp(14, .semibold)).foregroundStyle(.white.opacity(0.75))
                }
                Spacer()
                Image(systemName: unit.symbol).font(.system(size: 34, weight: .heavy)).foregroundStyle(.white.opacity(0.9))
            }
            .padding(18)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous).fill(unlocked ? Color.dpBlueDark : Color.dpStroke).offset(y: 5)
                    RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous).fill(unlocked ? Color.dpBlue : Color.dpCardRaised)
                }
            )
            .padding(.bottom, 5)
            .rise(0.05)

            ForEach(Array(unit.lessons.enumerated()), id: \.element.id) { i, lesson in
                LessonNode(lesson: lesson,
                           state: state(of: lesson)) { open(lesson) }
                    .offset(x: zigzag(i))
                    .rise(index: i, step: 0.06, base: 0.1)
                    .id(lesson.id)
            }
        }
    }

    private func state(of lesson: Lesson) -> LessonNode.NodeState {
        if passed.contains(lesson.id) { return .done }
        if lesson.id == currentLessonID { return .current }
        return Curriculum.isUnlocked(lesson.id, passed: passed) ? .open : .locked
    }

    private func zigzag(_ i: Int) -> CGFloat { [0, 60, 0, -60][i % 4] }
}

struct LessonNode: View {
    enum NodeState { case locked, open, current, done }
    let lesson: Lesson
    let state: NodeState
    let action: () -> Void
    @State private var bounce = false

    var body: some View {
        VStack(spacing: 8) {
            if state == .current {
                Text("Start")
                    .font(.dp(15, .heavy)).textCase(.uppercase).foregroundStyle(Color.dpBlue)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 12).fill(.white))
                    .offset(y: bounce ? -4 : 2)
                    .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: bounce)
                    .onAppear { bounce = true }
            }
            Button(action: action) {
                Image(systemName: symbol).font(.system(size: 30, weight: .heavy, design: .rounded))
            }
            .buttonStyle(NodeStyle(face: face, lip: lip, iconColor: iconColor, size: lesson.isCheckpoint ? 86 : 76))
            .disabled(state == .locked)
            .overlay {
                if state == .current {
                    Circle().strokeBorder(Color.dpBlue.opacity(0.35), lineWidth: 7)
                        .frame(width: 104, height: 104).offset(y: 2).allowsHitTesting(false)
                }
            }

            Text(lesson.title).font(.dp(14, .heavy)).foregroundStyle(state == .locked ? Color.dpTextFaint : .white)
        }
    }

    /// The node shows what the lesson is mostly about: its first breath-hold, or its first step.
    private var mainKind: ExerciseKind {
        lesson.items.first { $0.kind.isBreathHold }?.kind ?? lesson.items.first { $0.kind != .card }?.kind ?? .card
    }

    private var symbol: String {
        switch state {
        case .locked: "lock.fill"
        case .done: lesson.isCheckpoint ? "trophy.fill" : "checkmark"
        case .open, .current: lesson.isCheckpoint ? "trophy.fill" : mainKind.symbol
        }
    }
    private var face: Color {
        switch state {
        case .locked: .dpCardRaised
        case .done: lesson.isCheckpoint ? .dpGold : .dpBlue
        case .open, .current: .dpBlue
        }
    }
    private var lip: Color {
        switch state {
        case .locked: .dpStroke
        case .done: lesson.isCheckpoint ? .dpGoldDark : .dpBlueDark
        case .open, .current: .dpBlueDark
        }
    }
    private var iconColor: Color {
        switch state {
        case .locked: .dpTextFaint
        case .done: lesson.isCheckpoint ? .black : .white
        default: .white
        }
    }
}

private struct NodeStyle: ButtonStyle {
    let face: Color, lip: Color, iconColor: Color, size: CGFloat
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        ZStack {
            Ellipse().fill(lip).frame(width: size, height: size * 0.92).offset(y: 7)
            Ellipse().fill(face).frame(width: size, height: size * 0.92).offset(y: pressed ? 7 : 0)
                .overlay(Ellipse().fill(.white.opacity(0.16)).frame(width: size * 0.55, height: size * 0.22)
                    .offset(x: -size * 0.08, y: -size * 0.26 + (pressed ? 7 : 0)))
            configuration.label.foregroundStyle(iconColor).offset(y: pressed ? 7 : 0)
        }
        .frame(width: size, height: size + 7)
        .animation(.spring(response: 0.18, dampingFraction: 0.6), value: pressed)
        .onChange(of: pressed) { _, now in if now { Haptics.tap(); SFX.play(.tap) } }
    }
}

/// Today's training load as a little meter. Compact on the path (only shown once you've trained), full on Me.
struct LoadCard: View {
    let events: [LoadEvent]
    var compact = false

    var body: some View {
        let status = TrainingLoad.status(events, now: .now)
        let fill = TrainingLoad.fill(events, now: .now)
        let color: Color = switch status { case .fresh: .dpBlueLight; case .warm: .dpGreen; case .heavy: .dpOrange; case .done: .dpRed }
        if !compact || status != .fresh {
            HStack(spacing: 12) {
                Image(systemName: status >= .heavy ? "bed.double.fill" : "gauge.with.dots.needle.50percent")
                    .font(.dp(22, .heavy)).foregroundStyle(color).frame(width: 30)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Today: \(status.title)").font(.dp(15, .heavy)).foregroundStyle(.white)
                        Spacer()
                        Text("\(TrainingLoad.today(events, now: .now).count) sessions").font(.dp(12, .bold)).foregroundStyle(Color.dpTextDim)
                    }
                    ChunkyProgressBar(value: max(0.04, fill), color: color, height: 10)
                    Text(status.message).font(.dp(12, .semibold)).foregroundStyle(Color.dpTextDim)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous).fill(Color.dpCard)
                .overlay(RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous).strokeBorder(color.opacity(0.35), lineWidth: 1.5)))
        }
    }
}

/// "Practice deck · 3 to review" card, shown while the deck has anything in it.
struct DeckCard: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: { Haptics.tap(); SFX.play(.tap); action() }) {
            HStack(spacing: 14) {
                Image(systemName: "rectangle.stack.fill").font(.dp(22, .heavy)).foregroundStyle(.black)
                    .frame(width: 52, height: 52).background(Circle().fill(Color.dpGold))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Practice deck").font(.dp(18, .heavy)).foregroundStyle(.white)
                    Text("\(count) to review").font(.dp(14, .semibold)).foregroundStyle(Color.dpTextDim)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.dp(16, .heavy)).foregroundStyle(Color.dpTextFaint)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous).fill(Color.dpCard)
                .overlay(RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous).strokeBorder(Color.dpGold.opacity(0.35), lineWidth: 2)))
        }
        .buttonStyle(.plain)
    }
}
