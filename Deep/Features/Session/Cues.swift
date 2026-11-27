import AVFoundation
import Foundation

/// Soft synthesized chimes so you can train with your eyes closed. Mixes with music and respects the silent switch.
@MainActor
enum Cues {
    enum Sound: CaseIterable { case inhale, exhale, hold, breathe, tick, done }

    static var enabled: Bool { UserDefaults.standard.object(forKey: "soundCues") as? Bool ?? true }

    private static var players: [Sound: AVAudioPlayer] = [:]
    private static var ready = false

    static func prepare() {
        guard !ready else { return }
        ready = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for s in Sound.allCases {
            let p = try? AVAudioPlayer(data: wav(for: s))
            p?.prepareToPlay()
            players[s] = p
        }
    }

    static func play(_ s: Sound) {
        guard enabled else { return }
        prepare()
        guard let p = players[s] else { return }
        p.currentTime = 0
        p.play()
    }

    /// (frequencies, seconds, volume)
    private static func spec(_ s: Sound) -> ([Double], Double, Double) {
        switch s {
        case .inhale: ([523.25, 659.25], 0.5, 0.25)
        case .exhale: ([659.25, 523.25], 0.5, 0.22)
        case .hold: ([392.0, 587.33], 0.9, 0.35)
        case .breathe: ([783.99, 1046.5], 0.9, 0.35)
        case .tick: ([880.0], 0.12, 0.25)
        case .done: ([523.25, 659.25, 783.99], 1.2, 0.35)
        }
    }

    /// A tiny mono 16-bit WAV: notes played one after another with a bell-like decay.
    private static func wav(for s: Sound) -> Data {
        let (notes, length, volume) = spec(s)
        let rate = 44_100.0
        let total = Int(rate * length)
        let per = total / notes.count
        var samples = [Int16](repeating: 0, count: total)
        for (n, f) in notes.enumerated() {
            for i in 0..<per {
                let t = Double(i) / rate
                let env = min(1, t * 80) * exp(-t * (notes.count == 1 ? 25 : 5))
                let v = (sin(2 * .pi * f * t) + 0.3 * sin(4 * .pi * f * t)) / 1.3 * env * volume
                samples[n * per + i] = Int16(max(-1, min(1, v)) * Double(Int16.max))
            }
        }
        var d = Data()
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        let bytes = UInt32(samples.count * 2)
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + bytes); d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1); u32(UInt32(rate)); u32(UInt32(rate) * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(bytes)
        samples.withUnsafeBytes { d.append(contentsOf: $0) }
        return d
    }
}
