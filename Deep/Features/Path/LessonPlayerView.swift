import DeepCore
import SwiftData
import SwiftUI

struct LessonPlayerView: View {
    let lesson: Lesson
    let pb: Double

    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var scores: [(ExerciseRef, Int)] = []
    @State private var openHolds: [Double] = []
    @State private var outcome: LessonOutcome?
    @State private var confirmQuit = false
    @State private var exercises: [Exercise] = []
    @State private var started = false
    @State private var attempt = 0
    @State private var musicToken: UUID?

    var body: some View {
        VStack(spacing: 0) {
            if let outcome {
                CelebrationView(outcome: outcome, onContinue: { dismiss() }, onRetry: lesson.hasBreathHold ? nil : restart)
            } else {
                HStack(spacing: 14) {
                    Button { if started { confirmQuit = true } else { dismiss() } } label: {
                        Image(systemName: "xmark").font(.dp(20, .heavy)).foregroundStyle(Color.dpTextDim)
                            .frame(width: 36, height: 36)
                    }
                    ChunkyProgressBar(value: exercises.isEmpty ? 0 : Double(index) / Double(exercises.count))
                }
                .padding(.horizontal, Metrics.gutter).padding(.vertical, 10)

                if !started {
                    intro.transition(.opacity)
                } else if index < exercises.count {
                    ExerciseView(exercise: exercises[index], pb: pb) { score, result in
                        scores.append((lesson.items[index], score))
                        if let r = result { openHolds += r.holds.filter { $0.planned == nil }.map(\.held) }
                        if index + 1 < exercises.count {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { index += 1 }
                        } else {
                            finish()
                        }
                    }
                    .id("\(attempt)-\(index)")
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
                }
            }
        }
        .screenBackground()
        .onAppear {
            if musicToken == nil { musicToken = Music.shared.enter(.lesson) }
            if exercises.isEmpty { exercises = lesson.exercises(pb: pb) }
            #if DEBUG
            if DebugArgs.has("-skipIntro") { started = true }
            #endif
        }
        .onDisappear { ProgressStore.syncTheme(ctx); Music.shared.leave(musicToken); musicToken = nil } // new tier colours apply once you're back on the path
        .confirmationDialog("Quit this lesson? Progress in it will be lost.", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Quit", role: .destructive) { dismiss() }
            Button("Keep going", role: .cancel) {}
        }
    }

    /// Small "what this lesson is for" card before the first exercise.
    private var intro: some View {
        let unit = Curriculum.unit(of: lesson.id)
        let minutes = max(1, Int((exercises.reduce(0) { $0 + $1.estimatedDuration } / 60).rounded()))
        return VStack(alignment: .leading, spacing: 18) {
            Spacer()
            if lesson.id == PracticeDeck.lessonID {
                Label("Practice deck", systemImage: "rectangle.stack.fill").font(.dp(14, .heavy)).textCase(.uppercase).tracking(1)
                    .foregroundStyle(Color.dpGold)
            }
            if let unit {
                Text("Unit \(unit.id) · \(unit.title)").font(.dp(14, .heavy)).textCase(.uppercase).tracking(1)
                    .foregroundStyle(Color.dpBlueLight)
            }
            Text(lesson.title).font(.dp(34, .heavy)).foregroundStyle(.white).rise(0.05)
            Card(fill: .dpBlueDeep) {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Goal", systemImage: "scope").font(.dp(13, .heavy)).textCase(.uppercase).tracking(1)
                        .foregroundStyle(Color.dpGold)
                    Text(lesson.goal).font(.dp(18, .bold)).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .rise(0.15)
            HStack(spacing: 8) {
                Pill(text: "\(exercises.count) steps", icon: "list.bullet")
                Pill(text: "~\(minutes) min", icon: "clock")
                Pill(text: lesson.intensity.name, icon: "gauge.with.dots.needle.33percent",
                     color: lesson.intensity >= .hard ? .dpOrange : .dpBlueLight)
            }
            if lesson.hasBreathHold {
                Label("Sit or lie down somewhere soft. Never in or near water. Stop if you feel dizzy.",
                      systemImage: "exclamationmark.shield.fill")
                    .font(.dp(14, .bold)).foregroundStyle(Color.dpOrange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Spacer()
            Button("Start") {
                Haptics.tap()
                withAnimation(.easeInOut(duration: 0.25)) { started = true }
            }
            .buttonStyle(.chunky)
            .rise(0.3)
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.bottom, 12)
    }

    private func finish() {
        outcome = ProgressStore.record(lesson: lesson, results: scores, openHolds: openHolds, ctx)
        Haptics.success()
    }

    /// Retry straight away is only offered for lessons without holds: tired lungs need a rest first.
    private func restart() {
        attempt += 1
        exercises = lesson.exercises(pb: pb)
        started = true
        outcome = nil
        scores = []
        openHolds = []
        index = 0
    }
}
