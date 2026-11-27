import DeepCore
import SwiftUI

/// Shown before a session when today's training is already heavy. Never blocks: it makes you choose.
struct LoadWarningView: View {
    let warning: LoadWarning
    let onRest: () -> Void
    let onContinue: () -> Void

    private var color: Color { warning.level == .stop ? .dpRed : .dpOrange }

    var body: some View {
        VStack(spacing: 18) {
            Capsule().fill(Color.dpStroke).frame(width: 40, height: 5).padding(.top, 10)
            Image(systemName: warning.symbol).font(.system(size: 40, weight: .heavy)).foregroundStyle(color)
                .frame(width: 92, height: 92).background(Circle().fill(color.opacity(0.16)))
                .padding(.top, 8)
            Text(warning.title).font(.dp(26, .heavy)).foregroundStyle(.white).multilineTextAlignment(.center)
            Text(warning.message).font(.dp(16, .semibold)).foregroundStyle(Color.dpTextDim)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            Label("Stop right away if you feel dizzy, tingly or strange.", systemImage: "hand.raised.fill")
                .font(.dp(13, .bold)).foregroundStyle(color)
            Spacer(minLength: 0)
            Button("Rest instead", action: onRest).buttonStyle(.chunky)
            if warning.level == .stop {
                Button("I understand, continue anyway", action: onContinue)
                    .font(.dp(14, .bold)).foregroundStyle(Color.dpTextDim).padding(.bottom, 6)
            } else {
                Button("Continue anyway", action: onContinue).buttonStyle(.chunky(.secondary))
            }
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.bottom, 10)
        .presentationDetents([.height(560)])
        .presentationBackground(Color.dpBackground)
        .onAppear { Haptics.warning() }
    }
}

extension LoadWarning: @retroactive Identifiable {
    public var id: String { title }
}
