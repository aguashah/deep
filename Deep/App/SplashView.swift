import SwiftUI

/// Launch moment: bubbles rise out of the dark, a soft blob forms the logo, then everything sinks away into the app.
struct SplashView: View {
    let onDone: () -> Void
    @State private var start = Date()
    @State private var showLogo = false
    @State private var showWord = false
    @State private var leaving = false

    private struct Bubble { let x: Double, size: Double, delay: Double, speed: Double, sway: Double }
    @State private var bubbles: [Bubble] = (0..<26).map { _ in
        Bubble(x: .random(in: 0.05...0.95), size: .random(in: 6...30), delay: .random(in: 0...0.9),
               speed: .random(in: 0.45...0.9), sway: .random(in: 0...6.28))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            // Light from the surface.
            RadialGradient(colors: [Color.dpBlue.opacity(0.35), .clear], center: .top, startRadius: 0, endRadius: 520)
                .ignoresSafeArea()
                .opacity(showLogo ? 1 : 0)

            TimelineView(.animation) { tl in
                let t = tl.date.timeIntervalSince(start)
                Canvas { ctx, size in
                    for b in bubbles {
                        let lt = t - b.delay
                        guard lt > 0 else { continue }
                        let y = size.height + 30 - lt * b.speed * size.height
                        guard y > -40 else { continue }
                        let x = b.x * size.width + sin(lt * 3 + b.sway) * 10
                        let rect = CGRect(x: x - b.size / 2, y: y - b.size / 2, width: b.size, height: b.size)
                        ctx.stroke(Path(ellipseIn: rect), with: .color(Color.dpBlueLight.opacity(0.7)), lineWidth: max(1.5, b.size / 10))
                        ctx.fill(Path(ellipseIn: rect), with: .color(Color.dpBlue.opacity(0.15)))
                        let shine = CGRect(x: x - b.size * 0.25, y: y - b.size * 0.3, width: b.size * 0.22, height: b.size * 0.22)
                        ctx.fill(Path(ellipseIn: shine), with: .color(.white.opacity(0.7)))
                    }
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    TimelineView(.animation) { tl in
                        let t = tl.date.timeIntervalSinceReferenceDate
                        ZStack {
                            Blob(phase: t * 0.5, wobble: 0.07, seed: 1).fill(Color.dpBlue.opacity(0.25)).frame(width: 190, height: 190)
                            Blob(phase: t * 0.7, wobble: 0.05, seed: 3).fill(Color.dpBlue).frame(width: 130, height: 130)
                        }
                    }
                    Image(systemName: "water.waves").font(.system(size: 50, weight: .heavy)).foregroundStyle(.white)
                }
                .scaleEffect(showLogo ? 1 : 0.1)
                .opacity(showLogo ? 1 : 0)

                VStack(spacing: 6) {
                    Text("Deep").font(.dp(46, .heavy)).foregroundStyle(.white)
                    Text("breathe · hold · dive").font(.dp(15, .bold)).tracking(2).foregroundStyle(Color.dpBlueLight)
                }
                .opacity(showWord ? 1 : 0)
                .offset(y: showWord ? 0 : 14)
            }
        }
        .scaleEffect(leaving ? 1.25 : 1)
        .opacity(leaving ? 0 : 1)
        .task {
            start = Date()
            SFX.play(.bubbles)
            try? await Task.sleep(for: .milliseconds(350))
            Haptics.gentle()
            withAnimation(.spring(response: 0.7, dampingFraction: 0.6)) { showLogo = true }
            try? await Task.sleep(for: .milliseconds(500))
            withAnimation(.easeOut(duration: 0.5)) { showWord = true }
            try? await Task.sleep(for: .milliseconds(1250))
            SFX.play(.bubble)
            withAnimation(.easeIn(duration: 0.55)) { leaving = true }
            try? await Task.sleep(for: .milliseconds(600))
            onDone()
        }
    }
}
