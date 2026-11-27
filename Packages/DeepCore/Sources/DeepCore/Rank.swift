import Foundation

/// Diver tiers, earned with XP. Humans first (land → water → depth), then the sea's real breath-hold champions.
/// Every tier but the last has three divisions (I → III).
public enum Tier: Int, CaseIterable, Comparable, Sendable {
    case landLubber, paddler, surfer, snorkeler, diver, freediver
    case seaOtter, dolphin, penguin, seal, spermWhale, beakedWhale

    public var name: String {
        switch self {
        case .landLubber: "Land Lubber"
        case .paddler: "Paddler"
        case .surfer: "Surfer"
        case .snorkeler: "Snorkeler"
        case .diver: "Diver"
        case .freediver: "Freediver"
        case .seaOtter: "Sea Otter"
        case .dolphin: "Dolphin"
        case .penguin: "Emperor Penguin"
        case .seal: "Weddell Seal"
        case .spermWhale: "Sperm Whale"
        case .beakedWhale: "Beaked Whale"
        }
    }

    /// One line shown in the rank ladder. For the animals: how long the real thing holds its breath.
    public var fact: String {
        switch self {
        case .landLubber: "Feet firmly on the sand. Everyone starts here."
        case .paddler: "Splashing in the shallows."
        case .surfer: "Can take a wave on the head and come up smiling."
        case .snorkeler: "Face in the water, calm and curious."
        case .diver: "Comfortable below the surface."
        case .freediver: "One breath, total calm. The human record is over 11 minutes."
        case .seaOtter: "Real sea otters hold about 5 minutes while foraging."
        case .dolphin: "Bottlenose dolphins stay down 8 to 10 minutes."
        case .penguin: "Emperor penguins can dive for over 20 minutes."
        case .seal: "Weddell seals hunt under Antarctic ice for up to 80 minutes."
        case .spermWhale: "Sperm whales dive for 90 minutes to hunt squid."
        case .beakedWhale: "Cuvier's beaked whale: the champion. One dive lasted 3 h 42 min."
        }
    }

    public var isAnimal: Bool { self >= .seaOtter }

    /// XP needed to enter the tier.
    public var minXP: Int { [0, 60, 150, 280, 450, 650, 900, 1200, 1550, 1950, 2400, 3000][rawValue] }

    public var next: Tier? { Tier(rawValue: rawValue + 1) }

    /// XP needed for division 1, 2 or 3 of this tier.
    public func divisionXP(_ division: Int) -> Int {
        guard let next else { return minXP }
        let step = Double(next.minXP - minXP) / 3
        return minXP + Int((step * Double(division - 1)).rounded(.up))
    }
    public var hasDivisions: Bool { self != .beakedWhale }

    public static func < (a: Tier, b: Tier) -> Bool { a.rawValue < b.rawValue }
}

public struct Rank: Equatable, Sendable {
    public let tier: Tier
    /// 1...3 (always 1 at the top).
    public let division: Int
    /// 0...1 progress to the next division (1 at the top).
    public let progress: Double
    /// XP still needed for the next division or tier; nil at the very top.
    public let xpToNext: Int?
    public let xp: Int

    public var title: String {
        tier.hasDivisions ? "\(tier.name) \(["I", "II", "III"][division - 1])" : tier.name
    }

    public static func forXP(_ xp: Int) -> Rank {
        let xp = max(0, xp)
        let tier = Tier.allCases.last { xp >= $0.minXP } ?? .landLubber
        guard let next = tier.next else {
            return Rank(tier: tier, division: 1, progress: 1, xpToNext: nil, xp: xp)
        }
        let span = Double(next.minXP - tier.minXP)
        let step = span / 3
        let into = Double(xp - tier.minXP)
        let division = min(3, Int(into / step) + 1)
        let divStart = Double(tier.minXP) + step * Double(division - 1)
        let divEnd = division == 3 ? Double(next.minXP) : divStart + step
        let progress = min(1, max(0, (Double(xp) - divStart) / (divEnd - divStart)))
        return Rank(tier: tier, division: division, progress: progress,
                    xpToNext: Int((divEnd - Double(xp)).rounded(.up)), xp: xp)
    }

    /// Ordering value: tier, then division.
    public var level: Int { tier.rawValue * 3 + division }
}
