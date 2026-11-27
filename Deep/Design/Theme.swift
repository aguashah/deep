import SwiftUI
import UIKit

// MARK: - Palette (ocean blue on black)

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    static let dpBackground = Color(hex: 0x000000)
    static let dpCard = Color(hex: 0x0D1218)
    static let dpCardRaised = Color(hex: 0x16202A)
    static let dpStroke = Color(hex: 0x1F2B37)

    // The accent family follows the diver's tier (see TierTheme). Land Lubber is the original ocean blue.
    static var dpBlue: Color { TierTheme.current.primary }
    static var dpBlueDark: Color { TierTheme.current.dark }
    static var dpBlueLight: Color { TierTheme.current.light }
    static var dpBlueDeep: Color { TierTheme.current.deep }

    static let dpGold = Color(hex: 0xFFC53D)
    static let dpGoldDark = Color(hex: 0xC48A00)
    static let dpOrange = Color(hex: 0xFF8A1F)
    static let dpRed = Color(hex: 0xFF4D5A)
    static let dpRedDark = Color(hex: 0xB8242F)
    static let dpGreen = Color(hex: 0x2BD98B)
    static let dpGreenDark = Color(hex: 0x14935A)

    static let dpText = Color.white
    static let dpTextDim = Color(hex: 0x8B99A8)
    static let dpTextFaint = Color(hex: 0x4A5664)
}

// MARK: - Type: SF Pro Rounded, bold

extension Font {
    static func dp(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

enum Metrics {
    static let gutter: CGFloat = 20
    static let corner: CGFloat = 20
    static let lip: CGFloat = 5
}

// MARK: - Haptics

@MainActor
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let notify = UINotificationFeedbackGenerator()

    static var enabled: Bool { UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true }

    static func tap() { guard enabled else { return }; light.impactOccurred() }
    static func tick() { guard enabled else { return }; rigid.impactOccurred(intensity: 0.6) }
    static func gentle() { guard enabled else { return }; soft.impactOccurred(intensity: 0.8) }
    static func strong() { guard enabled else { return }; heavy.impactOccurred() }
    static func success() { guard enabled else { return }; notify.notificationOccurred(.success) }
    static func warning() { guard enabled else { return }; notify.notificationOccurred(.warning) }
    static func error() { guard enabled else { return }; notify.notificationOccurred(.error) }
}
