import SwiftUI
import DeepCore

/// Colours and badge style for each tier. The whole app's accent recolours when you rank up:
/// sunlit blues at the surface, getting deeper and more bioluminescent as you sink.
struct TierTheme: Equatable {
    let tier: Tier
    let primary: Color
    let dark: Color
    let light: Color
    let deep: Color
    /// Badge fill, top to bottom.
    let gradient: [Color]
    let symbol: String
    /// Animal tiers show an emoji on the badge instead of a symbol.
    let emoji: String?

    /// The active theme. Set by RootView from the active profile's XP.
    nonisolated(unsafe) static var current = TierTheme.for(.landLubber)

    /// 0 = flat … 4 = fully animated. Higher tiers get rims, fins, rays and shimmer.
    var flair: Int {
        switch tier {
        case .landLubber, .paddler: 0
        case .surfer, .snorkeler: 1
        case .diver, .freediver, .seaOtter: 2
        case .dolphin, .penguin, .seal, .spermWhale: 3
        case .beakedWhale: 4
        }
    }

    private static func t(_ tier: Tier, _ p: UInt32, _ d: UInt32, _ l: UInt32, _ deep: UInt32, _ g: [UInt32],
                          _ symbol: String, _ emoji: String? = nil) -> TierTheme {
        TierTheme(tier: tier, primary: Color(hex: p), dark: Color(hex: d), light: Color(hex: l), deep: Color(hex: deep),
                  gradient: g.map { Color(hex: $0) }, symbol: symbol, emoji: emoji)
    }

    static func `for`(_ tier: Tier) -> TierTheme {
        switch tier {
        case .landLubber: t(tier, 0x1E90FF, 0x0F5FC2, 0x8CC8FF, 0x061A33, [0x5AB0FF, 0x0F5FC2], "figure.stand")
        case .paddler:    t(tier, 0x0EA5E9, 0x0369A1, 0x7DD3FC, 0x05263A, [0x5CCBF5, 0x0369A1], "figure.pool.swim")
        case .surfer:     t(tier, 0x06B6D4, 0x0E7490, 0x67E8F9, 0x042C35, [0x4FE0F2, 0x0E7490], "figure.surfing")
        case .snorkeler:  t(tier, 0x14B8A6, 0x0F766E, 0x5EEAD4, 0x04302B, [0x4DE0CC, 0x0F766E], "figure.open.water.swim")
        case .diver:      t(tier, 0x2F7DF6, 0x1D4FB8, 0x93C0FF, 0x0A1A3D, [0x6EA8FF, 0x1D4FB8], "arrow.down.to.line", "🤿")
        case .freediver:  t(tier, 0x3B5BDB, 0x26399A, 0xA5B8FF, 0x0D1440, [0x7C93F5, 0x26399A], "lungs.fill", "🧜")
        case .seaOtter:   t(tier, 0x0D9488, 0x0B6158, 0x6EE7D8, 0x032724, [0x46C9B8, 0x0B6158], "pawprint.fill", "🦦")
        case .dolphin:    t(tier, 0x0284C7, 0x075985, 0x93D7FF, 0x031D30, [0x7AD0FF, 0x075985, 0x032E4D], "fish.fill", "🐬")
        case .penguin:    t(tier, 0x4F7CFF, 0x2A4FC4, 0xC7D7FF, 0x0B1540, [0xE6EEFF, 0x4F7CFF, 0x1C2E80], "snowflake", "🐧")
        case .seal:       t(tier, 0x4F46E5, 0x3730A3, 0xB4B0FF, 0x110E3A, [0x9C97FF, 0x3730A3, 0x1A1660], "drop.fill", "🦭")
        case .spermWhale: t(tier, 0x6D28D9, 0x4C1D95, 0xC4B5FD, 0x1A0B3A, [0xB79CFF, 0x6D28D9, 0x2E1065], "water.waves", "🐋")
        case .beakedWhale: t(tier, 0x2563EB, 0x1E3A8A, 0xA5F3FC, 0x0A0F33, [0x22D3EE, 0x6366F1, 0xC026D3], "crown.fill", "🐳")
        }
    }

    /// Bioluminescent shimmer for the top tier's ring and text.
    static let aurora: [Color] = [Color(hex: 0x22D3EE), Color(hex: 0x6366F1), Color(hex: 0xC026D3),
                                  Color(hex: 0x5EEAD4), Color(hex: 0x22D3EE)]
}
