import DeepCore
import SwiftData
import SwiftUI

/// First run: welcome → how it works → safety agreement → optional baseline hold.
struct OnboardingView: View {
    @Environment(\.modelContext) private var ctx
    @State private var page = 0
    @State private var checks = [false, false, false, false]
    @State private var showBaseline = false

    private let rules = [
        ("drop.triangle.fill", "I'll only train on dry land. Never in, under or near water, not even the bath."),
        ("bed.double.fill", "I'll sit or lie down somewhere soft for every hold. Never while standing or driving."),
        ("hand.raised.fill", "I'll stop right away if I feel dizzy, tingly or strange."),
        ("cross.case.fill", "I don't have a heart, lung or seizure condition and I'm not pregnant, or I've checked with a doctor."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { i in
                    Capsule().fill(i <= page ? Color.dpBlue : Color.dpCardRaised).frame(height: 6)
                }
            }
            .padding(.horizontal, Metrics.gutter).padding(.top, 12)

            Group {
                switch page {
                case 0: welcome
                case 1: howItWorks
                case 2: safety
                default: baseline
                }
            }
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))
            .id(page)
        }
        .screenBackground()
        .fullScreenCover(isPresented: $showBaseline) {
            BaselineView { showBaseline = false; finish() }
        }
    }

    private func next() {
        Haptics.tap()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { page += 1 }
    }

    private func finish() {
        let p = ProgressStore.profile(ctx)
        p.hasOnboarded = true
        try? ctx.save()
    }

    private var welcome: some View {
        VStack(spacing: 26) {
            Spacer()
            HeroIcon(symbol: "water.waves", color: .dpBlue, size: 120)
            VStack(spacing: 12) {
                Text("Welcome to Deep").font(.dp(34, .heavy)).foregroundStyle(.white)
                Text("Hold your breath longer with short daily lessons: calm breathing, CO₂ and O₂ tables, and the science of diving.")
                    .font(.dp(17, .semibold)).foregroundStyle(Color.dpTextDim)
                    .multilineTextAlignment(.center).padding(.horizontal, 28)
            }
            Spacer(); Spacer()
            Button("Let's dive in", action: next).buttonStyle(.chunky).padding(.horizontal, Metrics.gutter).padding(.bottom, 12)
        }
    }

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            Text("How it works").font(.dp(32, .heavy)).foregroundStyle(.white)
            row("point.topleft.down.to.point.bottomright.curvepath.fill", "Lesson path",
                "Bite-sized lessons unlock one by one: breathing, safety, tables and tests.")
            row("figure.mind.and.body", "Free practice", "Box breathing, CO₂ and O₂ tables or a timed hold, any time you like.")
            row("lightbulb.fill", "Tips", "Short guides on technique, science and staying safe.")
            row("crown.fill", "Ranks", "Climb from Land Lubber to Surfer to Diver, then on to the ocean's champions: dolphins, seals and whales.")
            Spacer(); Spacer()
            Button("Next", action: next).buttonStyle(.chunky).padding(.bottom, 12)
        }
        .padding(.horizontal, Metrics.gutter)
    }

    private func row(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.dp(22, .heavy)).foregroundStyle(.white)
                .frame(width: 50, height: 50).background(Circle().fill(Color.dpBlue))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.dp(18, .heavy)).foregroundStyle(.white)
                Text(text).font(.dp(14, .semibold)).foregroundStyle(Color.dpTextDim).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var safety: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Image(systemName: "exclamationmark.shield.fill").font(.system(size: 44, weight: .heavy)).foregroundStyle(Color.dpOrange)
                        .padding(.top, 24)
                    Text("Safety first").font(.dp(32, .heavy)).foregroundStyle(.white)
                    Text("Breath holding can make you pass out without any warning. On a couch that's harmless. In water it can be fatal. Tick each one to continue.")
                        .font(.dp(15, .semibold)).foregroundStyle(Color.dpTextDim).fixedSize(horizontal: false, vertical: true)
                    ForEach(rules.indices, id: \.self) { i in
                        Button {
                            checks[i].toggle(); Haptics.tap()
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: checks[i] ? "checkmark.square.fill" : "square")
                                    .font(.dp(24, .heavy)).foregroundStyle(checks[i] ? Color.dpBlue : Color.dpTextFaint)
                                Text(rules[i].1).font(.dp(15, .bold)).foregroundStyle(.white)
                                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                            }
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(checks[i] ? Color.dpBlueDeep : Color.dpCard)
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(checks[i] ? Color.dpBlue : Color.dpStroke, lineWidth: 2)))
                        }
                        .buttonStyle(.plain)
                    }
                    Text("Deep is a training tool, not medical advice.").font(.dp(12, .semibold)).foregroundStyle(Color.dpTextFaint)
                }
            }
            Button("I agree") {
                let p = ProgressStore.profile(ctx)
                p.acceptedSafety = true
                try? ctx.save()
                next()
            }
            .buttonStyle(.chunky)
            .disabled(checks.contains(false))
            .padding(.bottom, 12)
        }
        .padding(.horizontal, Metrics.gutter)
    }

    private var baseline: some View {
        VStack(spacing: 24) {
            Spacer()
            HeroIcon(symbol: "timer", color: .dpBlue, size: 110)
            VStack(spacing: 12) {
                Text("How long can you hold?").font(.dp(30, .heavy)).foregroundStyle(.white).multilineTextAlignment(.center)
                Text("Lie down or sit comfortably. You'll breathe calmly for a minute, then hold for as long as feels comfortable. Not a max effort, just a starting point.")
                    .font(.dp(16, .semibold)).foregroundStyle(Color.dpTextDim)
                    .multilineTextAlignment(.center).padding(.horizontal, 24)
            }
            Spacer(); Spacer()
            VStack(spacing: 10) {
                Button("Test my hold") { showBaseline = true }.buttonStyle(.chunky)
                Button("Skip for now") { finish() }.buttonStyle(.chunky(.secondary))
            }
            .padding(.horizontal, Metrics.gutter).padding(.bottom, 12)
        }
    }
}

/// A relaxed hold that sets (or updates) your personal best.
struct BaselineView: View {
    let onFinish: () -> Void
    @Environment(\.modelContext) private var ctx
    @State private var held: Double?
    @State private var newPB = false
    @State private var musicToken: UUID?

    private let exercise = Exercise(kind: .maxHold, title: "Baseline hold",
                                    instructions: "One minute of slow breathing, one final breath, then hold. Tap Breathe when you want to stop.",
                                    content: .timed(Tables.maxHold(pb: nil, prepSeconds: 60)), intensity: .max)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: onFinish) {
                    Image(systemName: "xmark").font(.dp(20, .heavy)).foregroundStyle(Color.dpTextDim).frame(width: 36, height: 36)
                }
                Spacer()
            }
            .padding(.horizontal, Metrics.gutter).padding(.vertical, 10)
            if let held {
                VStack(spacing: 22) {
                    Spacer()
                    HeroIcon(symbol: "trophy.fill", color: .dpGold, size: 104)
                    Text(Format.mmss(held)).font(.system(size: 64, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                    Text(newPB ? "That's your baseline. Every table and hold now scales to it." : "Nice hold. Your best is still higher, so your tables stay the same.")
                        .font(.dp(16, .semibold)).foregroundStyle(Color.dpTextDim).multilineTextAlignment(.center).padding(.horizontal, 30)
                    Spacer()
                    Button("Done", action: onFinish).buttonStyle(.chunky).padding(.horizontal, Metrics.gutter).padding(.bottom, 12)
                }
                if newPB { ConfettiView() }
            } else {
                SessionView(exercise: exercise, pb: UserProfile.defaultPB) { result in
                    let h = result.longestOpenHold
                    if h > 0 {
                        newPB = ProgressStore.logHold(h, source: "test", ctx) != nil
                        ProgressStore.logLoad(.max, isLesson: false, ctx)
                        held = h
                    } else {
                        onFinish()
                    }
                }
            }
        }
        .screenBackground()
        .onAppear { if musicToken == nil { musicToken = Music.shared.enter(.lesson) } }
        .onDisappear { Music.shared.leave(musicToken); musicToken = nil }
    }
}
