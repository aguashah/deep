import Charts
import DeepCore
import SwiftData
import SwiftUI

/// Your rank, best hold, history, today's load and settings.
struct MeView: View {
    @Environment(\.modelContext) private var ctx
    @Query private var profiles: [UserProfile]
    private var user: UserProfile? { profiles.first(where: \.isActive) ?? profiles.first }

    @AppStorage("soundCues") private var soundCues = true
    @AppStorage("music") private var music = true
    @AppStorage("sfx") private var sfx = true
    @AppStorage("haptics") private var haptics = true
    @State private var showBaseline = false
    @State private var confirmReset = false
    @State private var showSafety = false

    var body: some View {
        ScrollView {
            if let u = user {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        ProfileButton(profile: u)
                        Text(u.name).font(.dp(28, .heavy)).foregroundStyle(.white)
                        Spacer()
                    }
                    RankCard(rank: u.rank).rise(0.03)
                    pbCard(u).rise(0.09)
                    stats(u).rise(0.15)
                    SectionTitle(text: "Today").padding(.top, 6)
                    LoadCard(events: u.loadEvents).rise(0.2)
                    SectionTitle(text: "Settings").padding(.top, 6)
                    settings
                }
                .padding(.horizontal, Metrics.gutter).padding(.vertical, 12)
            }
        }
        .screenBackground()
        .fullScreenCover(isPresented: $showBaseline) { BaselineView { showBaseline = false } }
        .sheet(isPresented: $showSafety) {
            TipDetail(tip: Content.tip("never-water")!)
                .presentationBackground(Color.dpBackground)
        }
        .confirmationDialog("Reset all progress for \(user?.name ?? "")? Lessons, XP, holds and streak are removed. This can't be undone.",
                            isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset progress", role: .destructive) { ProgressStore.resetProgress(ctx) }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func pbCard(_ u: UserProfile) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Best hold").font(.dp(12, .heavy)).textCase(.uppercase).tracking(1).foregroundStyle(Color.dpTextDim)
                        Text(u.hasPB ? Format.mmss(u.pbSeconds) : "–:––").font(.system(size: 44, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white).monospacedDigit()
                    }
                    Spacer()
                    if let animal = animalMatch(u.pbSeconds) {
                        Text(animal).font(.dp(13, .bold)).foregroundStyle(Color.dpBlueLight).multilineTextAlignment(.trailing)
                    }
                }
                let holds = u.holds
                if holds.count >= 2 {
                    Chart {
                        ForEach(holds) { h in
                            LineMark(x: .value("Date", h.date), y: .value("Seconds", h.seconds))
                                .interpolationMethod(.catmullRom)
                                .foregroundStyle(Color.dpBlue)
                            PointMark(x: .value("Date", h.date), y: .value("Seconds", h.seconds))
                                .foregroundStyle(h.wasPB ? Color.dpGold : Color.dpBlueLight)
                                .symbolSize(h.wasPB ? 70 : 30)
                        }
                    }
                    .chartYAxis {
                        AxisMarks { v in
                            AxisGridLine().foregroundStyle(Color.dpStroke)
                            AxisValueLabel { if let s = v.as(Double.self) { Text(Format.mmss(s)).font(.dp(10, .bold)).foregroundStyle(Color.dpTextDim) } }
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                            AxisValueLabel(format: .dateTime.day().month(.abbreviated)).foregroundStyle(Color.dpTextDim)
                        }
                    }
                    .frame(height: 150)
                } else {
                    Text("Your holds show up here as a chart. Gold dots are new records.")
                        .font(.dp(13, .semibold)).foregroundStyle(Color.dpTextDim)
                }
                Button(u.hasPB ? "Retest my hold" : "Test my hold") { showBaseline = true }
                    .buttonStyle(.chunky(.secondary, height: 46))
            }
        }
    }

    /// A playful comparison with the ranks' animals.
    private func animalMatch(_ s: Double) -> String? {
        guard s > 0 else { return nil }
        let mins = s / 60
        if mins >= 5 { return "Sea-otter territory 🦦" }
        if mins >= 3 { return "Deeper than most humans 🤿" }
        if mins >= 2 { return "Surfer lungs 🏄" }
        return nil
    }

    private func stats(_ u: UserProfile) -> some View {
        HStack(spacing: 10) {
            stat("flame.fill", "\(u.currentStreak)", "Streak", .dpOrange)
            stat("checkmark.seal.fill", "\(u.lessonsCompleted)", "Lessons", .dpBlueLight)
            stat("timer", Format.mmss(u.totalHoldTime), "Held", .dpGold)
        }
    }

    private func stat(_ icon: String, _ value: String, _ label: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.dp(18, .heavy)).foregroundStyle(color)
            Text(value).font(.dp(20, .heavy)).foregroundStyle(.white).monospacedDigit()
            Text(label).font(.dp(11, .heavy)).textCase(.uppercase).foregroundStyle(Color.dpTextDim)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.dpCard))
    }

    private var settings: some View {
        VStack(spacing: 0) {
            Toggle(isOn: $music) { Label("Ocean music", systemImage: "music.note") }
                .padding(14)
                .onChange(of: music) { Music.shared.update() }
            Divider().overlay(Color.dpStroke)
            Toggle(isOn: $sfx) { Label("Sound effects", systemImage: "speaker.wave.2.fill") }
                .padding(14)
            Divider().overlay(Color.dpStroke)
            Toggle(isOn: $soundCues) { Label("Session chimes", systemImage: "bell.fill") }
                .padding(14)
            Divider().overlay(Color.dpStroke)
            Toggle(isOn: $haptics) { Label("Haptics", systemImage: "iphone.radiowaves.left.and.right") }
                .padding(14)
            Divider().overlay(Color.dpStroke)
            Button { showSafety = true } label: {
                HStack { Label("Safety rules", systemImage: "exclamationmark.shield.fill"); Spacer(); Image(systemName: "chevron.right") }
                    .padding(14).contentShape(Rectangle())
            }
            Divider().overlay(Color.dpStroke)
            Button { confirmReset = true } label: {
                HStack { Label("Reset progress", systemImage: "arrow.counterclockwise"); Spacer() }
                    .foregroundStyle(Color.dpRed).padding(14).contentShape(Rectangle())
            }
        }
        .font(.dp(16, .bold)).foregroundStyle(.white).tint(.dpBlue)
        .buttonStyle(.plain)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.dpCard))
    }
}
