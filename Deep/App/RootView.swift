import DeepCore
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \UserProfile.createdAt) private var profiles: [UserProfile]
    @Environment(\.scenePhase) private var scenePhase

    private var active: UserProfile? { profiles.first(where: \.isActive) ?? profiles.first }

    var body: some View {
        // The accent colours follow the active diver's tier.
        let tier = active?.themeTier ?? .landLubber
        TierTheme.current = TierTheme.for(tier)
        return Group {
            if let p = active, !p.name.isEmpty {
                if p.hasOnboarded && p.acceptedSafety {
                    MainTabs().id(p.persistentModelID).transition(.opacity.combined(with: .scale(scale: 1.04)))
                } else {
                    OnboardingView().id(p.persistentModelID).transition(.opacity)
                }
            } else {
                NameSetupView(existing: active).transition(.opacity)
            }
        }
        .id(tier)
        .tint(.dpBlue)
        .animation(.easeInOut(duration: 0.5), value: stateKey)
        .screenBackground()
        .task {
            _ = ProgressStore.profile(ctx)
            ProgressStore.syncTheme(ctx)
            Music.shared.update()
        }
        .onChange(of: scenePhase) { _, phase in if phase == .active { Music.shared.update() } }
    }

    private var stateKey: String {
        guard let p = active else { return "none" }
        return "\(p.name.isEmpty)-\(p.hasOnboarded)-\(p.acceptedSafety)-\(p.createdAt.timeIntervalSince1970)"
    }
}

enum AppTab: Hashable { case path, practice, tips, me }

struct MainTabs: View {
    @State private var tab: AppTab = Self.initialTab

    static var initialTab: AppTab {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-tabPractice") { return .practice }
        if args.contains("-tabTips") { return .tips }
        if args.contains("-tabMe") { return .me }
        return .path
    }

    var body: some View {
        TabView(selection: $tab) {
            Tab("Dive", systemImage: "point.topleft.down.to.point.bottomright.curvepath.fill", value: AppTab.path) { PathView() }
            Tab("Practice", systemImage: "figure.mind.and.body", value: AppTab.practice) { PracticeView() }
            Tab("Tips", systemImage: "lightbulb.fill", value: AppTab.tips) { TipsView() }
            Tab("Me", systemImage: "person.crop.circle.fill", value: AppTab.me) { MeView() }
        }
        .onChange(of: tab) { Haptics.tick(); SFX.play(.tab) }
    }
}
