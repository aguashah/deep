import DeepCore
import SwiftUI

/// Soft, flat, slowly morphing blobs in one colour, in the spirit of calm meditation apps.
/// Three layers of the same hue: the light outer ones trail behind the solid core as it swells and shrinks,
/// so every breath feels like a gentle wave. No numbers on it: the screen around it carries the words.
struct BreathOrb: View {
    var kind: PhaseKind?
    /// 0…1 through the current phase.
    var progress: Double
    var size: CGFloat = 300

    private func ease(_ p: Double) -> Double {
        let p = min(1, max(0, p))
        return 0.5 - 0.5 * cos(.pi * p)
    }

    /// How "full of air" the orb is, 0…1. `lag` makes outer layers follow a little behind.
    private func fullness(lag: Double) -> Double {
        switch kind {
        case .inhale: ease(progress - lag)
        case .holdIn, .hold: 1
        case .exhale: 1 - ease(progress - lag)
        case .holdOut: 0
        case .breathe, nil: 0.4
        }
    }

    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            // Calm phases breathe on their own, very slowly, so the screen never looks frozen.
            let drift = (kind == .breathe || kind == nil || kind == .hold) ? 0.035 * sin(t * 0.9) : 0
            let calm = kind == .hold || kind == .holdIn || kind == .holdOut
            ZStack {
                layer(t, scale: 0.58 + 0.40 * (fullness(lag: 0.18) + drift), opacity: 0.14, wobble: 0.07, speed: 0.35, seed: 0)
                layer(t, scale: 0.47 + 0.34 * (fullness(lag: 0.09) + drift), opacity: 0.3, wobble: 0.055, speed: 0.5, seed: 2.1)
                layer(t, scale: 0.34 + 0.28 * (fullness(lag: 0) + drift), opacity: 1, wobble: calm ? 0.025 : 0.035, speed: 0.6, seed: 4.2)
                if kind == .hold { bubbles(t) }
            }
            .frame(width: size, height: size)
        }
    }

    private func layer(_ t: Double, scale: Double, opacity: Double, wobble: Double, speed: Double, seed: Double) -> some View {
        Blob(phase: t * speed, wobble: wobble, seed: seed)
            .fill(Color.dpBlue.opacity(opacity))
            .frame(width: size, height: size)
            .scaleEffect(scale)
            .rotationEffect(.radians(t * 0.05 + seed))
    }

    /// A few tiny bubbles drifting up past the orb while you hold.
    private func bubbles(_ t: Double) -> some View {
        ZStack {
            ForEach(0..<7, id: \.self) { i in
                let speed = 0.06 + Double(i % 3) * 0.025
                let y = (t * speed + Double(i) * 0.143).truncatingRemainder(dividingBy: 1)
                let x = Double((i * 47) % 100) / 100 - 0.5
                Circle()
                    .fill(Color.dpBlueLight.opacity(0.5 * sin(.pi * y)))
                    .frame(width: CGFloat(4 + (i % 3) * 3))
                    .offset(x: CGFloat(x + 0.04 * sin(t + Double(i))) * size * 0.9,
                            y: CGFloat(0.5 - y) * size)
            }
        }
    }
}

/// A circle with soft, slowly changing bumps.
struct Blob: Shape {
    var phase: Double
    var wobble: Double
    var seed: Double

    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY)
        let base = min(r.width, r.height) / 2 * (1 - wobble)
        let n = 120
        var pts: [CGPoint] = []
        pts.reserveCapacity(n)
        for i in 0..<n {
            let a = Double(i) / Double(n) * 2 * .pi
            let bump = 0.5 * sin(3 * a + phase + seed)
                + 0.3 * sin(2 * a - phase * 1.3 + seed * 2)
                + 0.2 * sin(5 * a + phase * 0.7 + seed * 3)
            let rr = base * (1 + wobble * bump)
            pts.append(CGPoint(x: c.x + rr * cos(a), y: c.y + rr * sin(a)))
        }
        var p = Path()
        p.addLines(pts)
        p.closeSubpath()
        return p
    }
}
