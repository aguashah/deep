import DeepCore
import SwiftData
import SwiftUI

struct CelebrationView: View {
    let outcome: LessonOutcome
    let onContinue: () -> Void
    /// nil hides "Try again" (e.g. after holds, when you should rest first).
    var onRetry: (() -> Void)?
    var isPractice = false

    @Query private var profiles: [UserProfile]
    @State private var shownScore = 0
    @State private var pop = false
    @State private var promotionDismissed = false

    private var user: UserProfile? { profiles.first(where: \.isActive) ?? profiles.first }
    private var events: [LoadEvent] { user?.loadEvents ?? [] }

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 22) {
                    HeroIcon(symbol: icon, color: outcome.newPB != nil || outcome.passed ? .dpGold : .dpBlue, size: 104)
                        .scaleEffect(pop ? 1 : 0.4)
                        .padding(.top, 40)

                    VStack(spacing: 8) {
                        Text(headline).font(.dp(32, .heavy)).foregroundStyle(.white).multilineTextAlignment(.center)
                        Text(subline).font(.dp(16, .semibold)).foregroundStyle(Color.dpTextDim).multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, Metrics.gutter)
                    .rise(0.15)

                    HStack(spacing: 12) {
                        tile("Score", "\(shownScore)", .dpBlue, "target").rise(0.3)
                        tile("XP", "+\(outcome.xpGained)", .dpGold, "star.fill").rise(0.4)
                        tile("Streak", "\(outcome.streakAfter)", .dpOrange, "flame.fill").rise(0.5)
                    }
                    .padding(.horizontal, Metrics.gutter)

                    if let pb = outcome.newPB {
                        banner("trophy.fill", .dpGold, "New personal best: \(Format.mmss(pb))",
                               "Your tables and holds now scale to this.")
                    } else if outcome.longestHold > 0 {
                        banner("timer", .dpBlueLight, "Longest hold: \(Format.mmss(outcome.longestHold))", nil)
                    }
                    if outcome.streakAfter > outcome.streakBefore && outcome.streakAfter > 1 {
                        Text("🔥 \(outcome.streakAfter)-day streak!").font(.dp(18, .heavy)).foregroundStyle(Color.dpOrange)
                    }
                    if outcome.deckAdded > 0 && !outcome.isDeckReview {
                        banner("rectangle.stack.fill", .dpGold, "Added to your practice deck",
                               "Review them from the card on the path or in Practice. Get one right and it leaves the deck.")
                    }
                    restCard
                }
                .padding(.bottom, 20)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    if !outcome.passed, let onRetry { Button("Try again", action: onRetry).buttonStyle(.chunky) }
                    Button("Continue", action: onContinue).buttonStyle(.chunky(outcome.passed ? .primary : .secondary))
                }
                .padding(.horizontal, Metrics.gutter).padding(.bottom, 12)
                .background(Color.dpBackground)
            }
            if outcome.passed || outcome.newPB != nil { ConfettiView() }
            if outcome.promoted && !promotionDismissed {
                PromotionView(from: outcome.rankBefore, to: outcome.rankAfter) {
                    withAnimation(.easeOut(duration: 0.3)) { promotionDismissed = true }
                }
                .transition(.opacity)
                .zIndex(2)
            }
        }
        .onAppear {
            if !outcome.promoted { SFX.play(outcome.newPB != nil ? .record : (outcome.passed ? .complete : .fail)) }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { pop = true }
            withAnimation(.easeOut(duration: 0.9).delay(0.2)) { shownScore = outcome.average }
        }
    }

    private var icon: String {
        if outcome.newPB != nil { return "trophy.fill" }
        if !outcome.passed { return "arrow.clockwise" }
        return outcome.isCheckpoint ? "trophy.fill" : "star.fill"
    }
    private var headline: String {
        if isPractice { return outcome.newPB != nil ? "New record!" : "Session done!" }
        if outcome.isDeckReview { return "Deck reviewed!" }
        return "Lesson complete!"
    }
    private var subline: String {
        if isPractice { return outcome.title }
        if outcome.isDeckReview {
            return outcome.deckCleared > 0 ? "\(outcome.deckCleared) cleared from your deck." : "Those stay in the deck for next time."
        }
        if outcome.deckAdded > 0 {
            return "\(outcome.deckAdded) to practise again later. \(outcome.deckAdded == 1 ? "It's" : "They're") in your practice deck."
        }
        return "Every calm breath counts."
    }

    /// Rest advice: a break nudge after several lessons, or a stronger note on a heavy day.
    @ViewBuilder private var restCard: some View {
        let status = TrainingLoad.status(events, now: .now)
        if status >= .heavy {
            banner("bed.double.fill", status == .done ? .dpRed : .dpOrange, status.title, status.message)
        } else if TrainingLoad.suggestsBreak(events, now: .now) {
            banner("cup.and.saucer.fill", .dpBlueLight, "Nice session! Time for a break?",
                   "Several lessons in a row. Your body adapts while you rest, so a few minutes off now makes the next holds better.")
        }
    }

    private func banner(_ icon: String, _ color: Color, _ title: String, _ text: String?) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.dp(22, .heavy)).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.dp(16, .heavy)).foregroundStyle(.white)
                if let text { Text(text).font(.dp(13, .semibold)).foregroundStyle(Color.dpTextDim).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(color.opacity(0.12)))
        .padding(.horizontal, Metrics.gutter)
    }

    private func tile(_ title: String, _ value: String, _ color: Color, _ icon: String) -> some View {
        VStack(spacing: 6) {
            Text(title).font(.dp(12, .heavy)).textCase(.uppercase).tracking(1).foregroundStyle(.black.opacity(0.7))
            HStack(spacing: 4) {
                Image(systemName: icon).font(.dp(18, .heavy))
                Text(value).font(.dp(24, .heavy)).contentTransition(.numericText())
            }
            .foregroundStyle(color)
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.dpBackground))
            .padding(.horizontal, 3).padding(.bottom, 3)
        }
        .padding(.top, 6)
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(color))
    }
}
