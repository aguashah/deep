import DeepCore
import SwiftUI

/// The big circle in every session: one solid disc in the tier colour, with lighter ripples of the
/// same colour around it. The disc and ripples swell as you breathe in and shrink as you breathe out.
/// Progress through the phase is a full-strength arc on the outer ring, in the same colour.
struct BreathOrb: View {
    var kind: PhaseKind?
    /// 0…1 through the current phase.
    var progress: Double
    var size: CGFloat = 270

    private var eased: Double { 0.5 - 0.5 * cos(.pi * min(1, max(0, progress))) }

    /// How "full of air" the orb is, 0…1.
    private var fullness: Double {
        switch kind {
        case .inhale: eased
        case .holdIn, .hold: 1
        case .exhale: 1 - eased
        case .holdOut: 0
        case .breathe, nil: 0.45
        }
    }

    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            // Resting and holding: a slow, gentle pulse so the screen never feels frozen.
            let idle = kind == .breathe || kind == nil || kind == .hold ? 0.025 * sin(t * (kind == .hold ? 0.8 : 1.2)) : 0
            let f = fullness + idle
            ZStack {
                // Ripples: same colour, lighter as they go out. They spread wider the fuller you are.
                ForEach(0..<3, id: \.self) { i in
                    let step = Double(3 - i)
                    Circle()
                        .fill(Color.dpBlue.opacity([0.10, 0.18, 0.30][i]))
                        .frame(width: size, height: size)
                        .scaleEffect(0.5 + 0.13 * step * (0.55 + 0.45 * f))
                }
                // Progress: a thin track and a full-strength arc on the outermost ripple.
                Circle().stroke(Color.dpBlue.opacity(0.18), lineWidth: 6)
                    .frame(width: size - 6, height: size - 6)
                Circle().trim(from: 0, to: max(0.001, progress))
                    .stroke(Color.dpBlue, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: size - 6, height: size - 6)
                    .opacity(kind == nil ? 0 : 1)
                // The solid core.
                Circle().fill(Color.dpBlue)
                    .frame(width: size, height: size)
                    .scaleEffect(0.44 + 0.15 * f)
            }
            .frame(width: size, height: size)
        }
        .animation(.easeInOut(duration: 0.35), value: kind)
    }
}
