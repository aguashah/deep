import DeepCore
import SwiftUI

/// One step of a lesson: a card to read, a quiz question, or a timed session.
struct ExerciseView: View {
    let exercise: Exercise
    let pb: Double
    /// Score 0–100, plus the session result for timed exercises.
    let onDone: (Int, SessionResult?) -> Void

    var body: some View {
        switch exercise.content {
        case .card(let tip):
            TipCardStep(tip: tip) { onDone(100, nil) }
        case .quiz(let q):
            QuizStep(question: q) { correct in onDone(correct ? 100 : 0, nil) }
        case .timed(let s):
            SessionView(exercise: exercise, pb: pb) { result in
                onDone(Scoring.score(kind: exercise.kind, result: result, pb: pb, plannedHolds: s.holdCount), result)
            }
        }
    }
}

struct TipCardStep: View {
    let tip: Tip
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        Image(systemName: tip.symbol).font(.dp(26, .heavy)).foregroundStyle(.white)
                            .frame(width: 58, height: 58)
                            .background(Circle().fill(tip.category == .safety ? Color.dpOrange : Color.dpBlue))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tip.category.title).font(.dp(12, .heavy)).textCase(.uppercase).tracking(1)
                                .foregroundStyle(tip.category == .safety ? Color.dpOrange : Color.dpBlueLight)
                            Text(tip.title).font(.dp(26, .heavy)).foregroundStyle(.white)
                        }
                    }
                    .padding(.top, 10)
                    Text(tip.summary).font(.dp(18, .bold)).foregroundStyle(Color.dpBlueLight).rise(0.08)
                    ForEach(Array(tip.body.enumerated()), id: \.offset) { i, para in
                        Card {
                            Text(para).font(.dp(16, .semibold)).foregroundStyle(.white.opacity(0.92))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .rise(index: i, step: 0.12, base: 0.18)
                    }
                }
                .padding(.horizontal, Metrics.gutter)
                .padding(.bottom, 20)
            }
            Button("Got it", action: onDone).buttonStyle(.chunky)
                .padding(.horizontal, Metrics.gutter).padding(.bottom, 10)
        }
    }
}

/// Duolingo-style multiple choice: pick, check, see the answer.
struct QuizStep: View {
    let question: QuizQuestion
    let onDone: (Bool) -> Void
    @State private var picked: Int?
    @State private var checked = false

    private var correct: Bool { picked == question.answer }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Label("Quick quiz", systemImage: "questionmark.bubble.fill")
                        .font(.dp(13, .heavy)).textCase(.uppercase).tracking(1).foregroundStyle(Color.dpGold)
                        .padding(.top, 10)
                    Text(question.prompt).font(.dp(24, .heavy)).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, 8)
                    ForEach(Array(question.options.enumerated()), id: \.offset) { i, option in
                        optionButton(i, option).rise(index: i, step: 0.08, base: 0.15)
                    }
                }
                .padding(.horizontal, Metrics.gutter)
            }
            if checked { feedback.transition(.move(edge: .bottom)) } else {
                Button("Check") {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { checked = true }
                    if correct { Haptics.success(); SFX.play(.correct) } else { Haptics.error(); SFX.play(.wrong) }
                }
                .buttonStyle(.chunky)
                .disabled(picked == nil)
                .padding(.horizontal, Metrics.gutter).padding(.bottom, 10)
            }
        }
    }

    private func optionButton(_ i: Int, _ text: String) -> some View {
        let isPicked = picked == i
        let showRight = checked && i == question.answer
        let showWrong = checked && isPicked && !correct
        let stroke: Color = showRight ? .dpGreen : showWrong ? .dpRed : isPicked ? .dpBlue : .dpStroke
        return Button {
            guard !checked else { return }
            picked = i
            Haptics.tap()
            SFX.play(.select)
        } label: {
            HStack {
                Text(text).font(.dp(17, .bold)).foregroundStyle(.white).multilineTextAlignment(.leading)
                Spacer()
                if showRight { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.dpGreen) }
                if showWrong { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.dpRed) }
            }
            .font(.dp(20, .heavy))
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(stroke).offset(y: 4)
                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(isPicked ? Color.dpBlueDeep : Color.dpCard)
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(stroke, lineWidth: 2))
                }
            )
            .padding(.bottom, 4)
        }
        .buttonStyle(.plain)
    }

    private var feedback: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(correct ? "Correct!" : "Not quite", systemImage: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.dp(22, .heavy)).foregroundStyle(correct ? Color.dpGreen : Color.dpRed)
            Text(question.explanation).font(.dp(15, .semibold)).foregroundStyle(.white.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
            Button("Continue") { onDone(correct) }
                .buttonStyle(.chunky(correct ? .primary : .danger))
        }
        .padding(Metrics.gutter)
        .background((correct ? Color.dpGreen : Color.dpRed).opacity(0.14).ignoresSafeArea(edges: .bottom))
    }
}
