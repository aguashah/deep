import DeepCore
import SwiftUI

/// Tutorials and tips library, grouped by topic. Lessons use the same cards.
struct TipsView: View {
    @State private var open: Tip?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Tips").font(.dp(32, .heavy)).foregroundStyle(.white)
                Text("Short guides on breathing, safety and the science of holding your breath.")
                    .font(.dp(15, .semibold)).foregroundStyle(Color.dpTextDim)
                ForEach(TipCategory.allCases, id: \.self) { c in
                    HStack(spacing: 8) {
                        Image(systemName: c.symbol)
                        Text(c.title).textCase(.uppercase).tracking(1.2)
                    }
                    .font(.dp(13, .heavy)).foregroundStyle(c == .safety ? Color.dpOrange : Color.dpTextDim)
                    .padding(.top, 10)
                    ForEach(Array(Content.tips(in: c).enumerated()), id: \.element.id) { i, tip in
                        Button { open = tip; Haptics.tap(); SFX.play(.tap) } label: { row(tip) }.buttonStyle(.plain)
                            .rise(index: i, step: 0.04)
                    }
                }
            }
            .padding(.horizontal, Metrics.gutter).padding(.vertical, 12)
        }
        .screenBackground()
        .sheet(item: $open) { tip in
            TipDetail(tip: tip)
                .presentationDetents([.large])
                .presentationBackground(Color.dpBackground)
        }
    }

    private func row(_ tip: Tip) -> some View {
        HStack(spacing: 14) {
            Image(systemName: tip.symbol).font(.dp(18, .heavy)).foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(tip.category == .safety ? Color.dpOrange : Color.dpBlue))
            VStack(alignment: .leading, spacing: 3) {
                Text(tip.title).font(.dp(16, .heavy)).foregroundStyle(.white)
                Text(tip.summary).font(.dp(13, .semibold)).foregroundStyle(Color.dpTextDim).lineLimit(2)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.dp(14, .heavy)).foregroundStyle(Color.dpTextFaint)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.dpCard))
    }
}

struct TipDetail: View {
    let tip: Tip
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            TipCardStep(tip: tip) { dismiss() }
                .padding(.top, 16)
        }
    }
}
