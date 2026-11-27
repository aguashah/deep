import Foundation

/// Tiny fast random numbers, safe to use on the audio thread.
public struct XorShift: Sendable {
    private var s: UInt64
    public init(seed: UInt64 = 0x9E37_79B9_7F4A_7C15) { s = seed == 0 ? 1 : seed }
    public mutating func next() -> UInt64 {
        s ^= s << 13; s ^= s >> 7; s ^= s << 17
        return s
    }
    /// -1…1
    public mutating func bipolar() -> Float { Float(Double(next() >> 11) / Double(1 << 53)) * 2 - 1 }
    /// lo…hi
    public mutating func range(_ lo: Double, _ hi: Double) -> Double { lo + (hi - lo) * Double(next() >> 11) / Double(1 << 53) }
}

/// An original, endlessly varying ocean soundscape, generated sample by sample:
/// surf (filtered noise rising and falling like waves), a slow drifting pad chord, and the odd soft "bubble" bell.
/// No recordings, so nothing to license.
public struct OceanAmbience: Sendable {
    public let sampleRate: Double
    private var rng = XorShift(seed: 0xDEE9)
    private var t: Double = 0

    // Surf
    private var brown: (Float, Float) = (0, 0)
    private var lp: (Float, Float) = (0, 0)
    private var waveT: Double = 0
    private var wavePeriod: Double = 10
    private var waveStrength: Double = 0.8

    // Pad: five voices that glide between chords.
    private static let chords: [[Double]] = [
        [146.83, 220.00, 277.18, 329.63, 440.00], // Dmaj9
        [123.47, 185.00, 246.94, 293.66, 369.99], // Bm7
        [98.00, 196.00, 246.94, 293.66, 369.99],  // Gmaj7
        [110.00, 220.00, 277.18, 329.63, 493.88], // A6/9
    ]
    private var chordIndex = 0
    private var chordT: Double = 0
    private var freqs: [Double] = OceanAmbience.chords[0]
    private var phases: [Double] = [0, 0, 0, 0, 0]
    private var phasesDetuned: [Double] = [0.3, 0.1, 0.7, 0.5, 0.9]

    // Bubbles: soft bells on a D major pentatonic.
    private static let bellNotes: [Double] = [587.33, 659.25, 739.99, 880.00, 987.77, 1174.66]
    private struct Bell: Sendable { var freq: Double; var phase: Double; var age: Double; var pan: Float }
    private var bells: [Bell] = []
    private var nextBell: Double = 4

    public init(sampleRate: Double = 44_100) { self.sampleRate = sampleRate }

    /// One stereo sample, roughly -0.7…0.7.
    public mutating func next() -> (Float, Float) {
        let dt = 1 / sampleRate
        t += dt

        // Waves: each one swells in over ~35% of its period, then washes out slowly.
        waveT += dt
        if waveT >= wavePeriod {
            waveT = 0
            wavePeriod = rng.range(8, 13)
            waveStrength = rng.range(0.55, 1)
        }
        let x = waveT / wavePeriod
        let swell = x < 0.35 ? (x / 0.35) * (x / 0.35) * (3 - 2 * (x / 0.35)) : exp(-(x - 0.35) * 4.5)
        let env = Float(0.12 + 0.88 * swell * waveStrength)
        brown.0 = (brown.0 + 0.02 * rng.bipolar()) * 0.997
        brown.1 = (brown.1 + 0.02 * rng.bipolar()) * 0.997
        let a = 0.03 + 0.12 * env
        lp.0 += a * (brown.0 - lp.0)
        lp.1 += a * (brown.1 - lp.1)
        let surfL = lp.0 * env * 1.6
        let surfR = lp.1 * env * 1.6

        // Pad: change chord every 20 s, gliding over a few seconds.
        chordT += dt
        if chordT >= 20 {
            chordT = 0
            chordIndex = (chordIndex + 1) % Self.chords.count
        }
        let target = Self.chords[chordIndex]
        let glide = 1 - exp(-dt / 2.5)
        var padL = 0.0, padR = 0.0
        for i in 0..<5 {
            freqs[i] += (target[i] - freqs[i]) * glide
            phases[i] += freqs[i] * dt
            phasesDetuned[i] += freqs[i] * 1.004 * dt
            if phases[i] > 1 { phases[i] -= 1 }
            if phasesDetuned[i] > 1 { phasesDetuned[i] -= 1 }
            let swellVoice = 0.65 + 0.35 * sin(2 * .pi * (0.05 + 0.013 * Double(i)) * t + Double(i))
            let amp = 0.022 * swellVoice * (i == 0 ? 1.3 : 1)
            padL += sin(2 * .pi * phases[i]) * amp
            padR += sin(2 * .pi * phasesDetuned[i]) * amp
        }
        // Fade the pad in over the first 6 s.
        let padIn = min(1, t / 6)

        // Bells.
        nextBell -= dt
        if nextBell <= 0 {
            nextBell = rng.range(3, 8)
            if bells.count < 3 {
                let n = Self.bellNotes[Int(rng.next() % UInt64(Self.bellNotes.count))]
                bells.append(Bell(freq: n, phase: 0, age: 0, pan: Float(rng.range(0.2, 0.8))))
            }
        }
        var bellL: Float = 0, bellR: Float = 0
        for i in bells.indices {
            bells[i].age += dt
            bells[i].phase += bells[i].freq * dt
            let b = bells[i]
            let e = min(1, b.age * 200) * exp(-b.age * 1.6)
            let v = Float((sin(2 * .pi * b.phase) + 0.25 * sin(2 * .pi * b.phase * 2.76)) * e * 0.03)
            bellL += v * (1 - b.pan)
            bellR += v * b.pan
        }
        bells.removeAll { $0.age > 4 }

        let l = surfL + Float(padL * padIn) + bellL
        let r = surfR + Float(padR * padIn) + bellR
        return (max(-0.95, min(0.95, l)), max(-0.95, min(0.95, r)))
    }
}

/// Short synthesized sounds (button pops, chimes, fanfares) as 16-bit mono WAV data.
public enum Synth {
    public enum Wave: Sendable { case sine, bell, soft, bubble }

    public struct Note: Sendable {
        public var freq: Double
        public var start: Double
        public var length: Double
        public var volume: Double
        public var wave: Wave
        /// Pitch glide to this frequency over the note (for pops and swooshes).
        public var glideTo: Double?
        public init(_ freq: Double, at start: Double, for length: Double, volume: Double = 0.3, wave: Wave = .bell, glideTo: Double? = nil) {
            self.freq = freq; self.start = start; self.length = length; self.volume = volume; self.wave = wave; self.glideTo = glideTo
        }
    }

    public static func render(_ notes: [Note], sampleRate: Double = 44_100) -> [Float] {
        let end = notes.map { $0.start + $0.length }.max() ?? 0
        var out = [Float](repeating: 0, count: Int(end * sampleRate) + 1)
        for n in notes {
            let s0 = Int(n.start * sampleRate)
            let count = Int(n.length * sampleRate)
            var phase = 0.0
            for i in 0..<count where s0 + i < out.count {
                let tt = Double(i) / sampleRate
                let k = tt / n.length
                let f = n.glideTo.map { n.freq + ($0 - n.freq) * k } ?? n.freq
                phase += f / sampleRate
                let attack = min(1, tt * 300)
                let release = min(1, (n.length - tt) * 60)
                let v: Double
                switch n.wave {
                case .sine:
                    v = sin(2 * .pi * phase) * attack * release
                case .bell:
                    v = (sin(2 * .pi * phase) + 0.35 * sin(4 * .pi * phase) + 0.12 * sin(2 * .pi * phase * 3.01))
                        / 1.47 * attack * exp(-tt * 6) * release
                case .bubble:
                    // A rising "bloop": pure tone, fast attack, quick watery decay.
                    v = sin(2 * .pi * phase) * min(1, tt * 900) * exp(-tt * 28) * release
                case .soft:
                    // Rounded triangle-ish tone for "wrong" buzzes.
                    v = (sin(2 * .pi * phase) + 0.3 * sin(6 * .pi * phase)) / 1.3 * attack * release * (1 - 0.5 * k)
                }
                out[s0 + i] += Float(v * n.volume)
            }
        }
        return out.map { max(-1, min(1, $0)) }
    }

    public static func wav(_ samples: [Float], sampleRate: Int = 44_100) -> Data {
        var d = Data()
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        let ints = samples.map { Int16($0 * Float(Int16.max)) }
        let bytes = UInt32(ints.count * 2)
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + bytes); d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1); u32(UInt32(sampleRate)); u32(UInt32(sampleRate) * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(bytes)
        ints.withUnsafeBytes { d.append(contentsOf: $0) }
        return d
    }
}
