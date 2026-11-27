import DeepCore
import SwiftUI

/// The big circle in every session. Swells as you breathe in, shrinks as you breathe out,
/// and fills with water while you hold.
struct BreathOrb: View {
    var kind: PhaseKind?
    /// 0…1 through the current phase.
    var progress: Double
    /// Open-ended hold past its goal.
    var pastTarget = false
    var size: CGFloat = 260

    private var eased: Double { 0.5 - 0.5 * cos(.pi * min(1, max(0, progress))) }

    private var scale: Double {
        switch kind {
        case .inhale: 0.62 + 0.38 * eased
        case .holdIn: 1
        case .exhale: 1 - 0.38 * eased
        case .holdOut: 0.62
        case .breathe: 0.78
        case .hold: 1
        case nil: 0.78
        }
    }

    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let breatheWobble = kind == .breathe || kind == nil ? 0.04 * sin(t * 1.2) : 0
            ZStack {
                // Glow.
                Circle().fill(Color.dpBlue.opacity(0.22))
                    .frame(width: size, height: size)
                    .blur(radius: 30)
                    .scaleEffect(scale + breatheWobble)
                // Track ring.
                Circle().stroke(Color.dpStroke, lineWidth: 10).frame(width: size * 0.96, height: size * 0.96)
                // Progress ring.
                Circle().trim(from: 0, to: progress)
                    .stroke(pastTarget ? Color.dpGold : Color.dpBlueLight, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: size * 0.96, height: size * 0.96)
                // Body.
                ZStack {
                    Circle().fill(RadialGradient(colors: [Color.dpBlue, Color.dpBlueDark, Color.dpBlueDeep],
                                                 center: .init(x: 0.4, y: 0.3), startRadius: 4, endRadius: size * 0.5))
                    if kind == .hold {
                        Wave(level: 0.12 + 0.8 * progress, phase: t * 2.2, amplitude: 6)
                            .fill(LinearGradient(colors: [Color.dpBlueLight.opacity(0.85), Color.dpBlue.opacity(0.9)],
                                                 startPoint: .top, endPoint: .bottom))
                        Wave(level: 0.1 + 0.8 * progress, phase: t * 1.6 + 1.5, amplitude: 4)
                            .fill(Color.white.opacity(0.12))
                        bubbles(t)
                    }
                    Circle().fill(.white.opacity(0.16)).frame(width: size * 0.4, height: size * 0.18)
                        .offset(x: -size * 0.1, y: -size * 0.24).blur(radius: 6)
                }
                .clipShape(Circle())
                .frame(width: size * 0.8, height: size * 0.8)
                .scaleEffect(scale + breatheWobble)
            }
            .frame(width: size, height: size)
        }
        .animation(.easeInOut(duration: 0.35), value: kind)
    }

    private func bubbles(_ t: Double) -> some View {
        ZStack {
            ForEach(0..<6, id: \.self) { i in
                let speed = 0.12 + Double(i % 3) * 0.05
                let y = 1 - ((t * speed + Double(i) * 0.17).truncatingRemainder(dividingBy: 1))
                Circle().stroke(.white.opacity(0.45), lineWidth: 1.5)
                    .frame(width: CGFloat(6 + (i % 3) * 4))
                    .offset(x: CGFloat(i * 23 % 90) - 45 + CGFloat(sin(t * 2 + Double(i)) * 6),
                            y: CGFloat(y - 0.5) * size * 0.8)
            }
        }
    }
}

/// Water surface across a box, filled below `level` (0 = empty, 1 = full).
struct Wave: Shape {
    var level: Double
    var phase: Double
    var amplitude: Double

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in r: CGRect) -> Path {
        var p = Path()
        let y0 = r.maxY - r.height * min(1, max(0, level))
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: y0))
        for x in stride(from: r.minX, through: r.maxX, by: 4) {
            let rel = (x - r.minX) / r.width
            p.addLine(to: CGPoint(x: x, y: y0 + sin(rel * 2 * .pi * 1.3 + phase) * amplitude))
        }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
