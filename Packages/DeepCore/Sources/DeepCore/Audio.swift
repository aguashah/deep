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

/// Original generative lo-fi music with an underwater feel, made sample by sample:
/// warm electric-piano chords on a slow jazzy loop (two bars per chord), soft bass, a quiet lazy swung beat,
/// watery bell plinks drifting through a ping-pong echo, and a slight tape wobble. No crackle or hiss. Nothing recorded, so nothing to license.
/// It never plays exactly the same twice: rhythms and melody notes vary every bar.
public struct LofiMusic: Sendable {
    public let sampleRate: Double
    private var rng = XorShift(seed: 0x10F1)
    private var n = 0                 // sample counter
    private var t: Double = 0

    // Timing: 72 BPM, swung 16ths.
    private let bpm = 64.0
    private let swing = 0.14
    private var step = -1
    private var nextStepAt = 0

    // Fmaj9 → Em9 → Dm9 → Cmaj9 (voicings as MIDI notes), bass roots below.
    private static let chords: [[Int]] = [[53, 57, 60, 64, 67], [52, 55, 59, 62, 66], [50, 53, 57, 60, 64], [52, 55, 59, 62, 64]]
    private static let roots: [Int] = [41, 40, 38, 36]
    /// Melody notes that sit well over each chord (C major pentatonic-ish, high register).
    private static let melody: [[Int]] = [[72, 76, 79, 81], [71, 74, 76, 79], [72, 74, 77, 81], [72, 76, 79, 83]]

    private enum Kind: Sendable { case keys, bell, bass, pad }
    private struct Voice: Sendable {
        var kind: Kind
        var freq: Double
        var phase: Double = 0
        var phase2: Double = 0
        var age: Double = 0
        var vel: Double
        var pan: Float
        var delay: Double = 0   // strum offset, seconds
    }
    private var voices: [Voice] = []

    // Drums
    private var kickAge = 9.0, kickVel = 0.0, kickPhase = 0.0
    private var snareAge = 9.0, snareVel = 0.0
    private var hatAge = 9.0, hatVel = 0.0
    private var snLP1: Float = 0, snLP2: Float = 0, hatLP: Float = 0

    // Echo (ping-pong)
    private var delayL: [Float]
    private var delayR: [Float]
    private var dPos = 0
    private let dLen: Int

    // Warmth
    private var lpL: Float = 0, lpR: Float = 0

    public init(sampleRate: Double = 44_100) {
        self.sampleRate = sampleRate
        dLen = Int(sampleRate * 60 / 64 * 0.75)  // dotted eighth
        delayL = [Float](repeating: 0, count: dLen)
        delayR = [Float](repeating: 0, count: dLen)
    }

    private static func hz(_ midi: Int) -> Double { 440 * pow(2, Double(midi - 69) / 12) }
    private mutating func chance(_ p: Double) -> Bool { rng.range(0, 1) < p }

    private mutating func trigger() {
        step += 1
        let s16 = sampleRate * 60 / bpm / 4
        let len = step % 2 == 0 ? s16 * (1 + swing) : s16 * (1 - swing)
        nextStepAt = n + Int(len)

        let bar = step / 16, pos = step % 16, ci = (bar / 2) % 4
        let firstBarOfChord = bar % 2 == 0
        let chord = Self.chords[ci]
        // Beat enters after 4 bars, and rests one bar in every eight.
        let drums = bar >= 4 && bar % 8 != 7

        // Keys: strum on the one, lighter hits on the offbeats.
        if pos == 0 && firstBarOfChord {
            for (i, m) in chord.enumerated() {
                voices.append(Voice(kind: .keys, freq: Self.hz(m), vel: 0.85 - Double(i) * 0.05, pan: 0.35 + Float(i) * 0.075, delay: Double(i) * 0.018))
            }
            for m in chord.prefix(3) { voices.append(Voice(kind: .pad, freq: Self.hz(m + 12), vel: 1, pan: Float(rng.range(0.2, 0.8)))) }
        } else if pos == 0, chance(0.5) {
            for (i, m) in chord.prefix(3).enumerated() { voices.append(Voice(kind: .keys, freq: Self.hz(m), vel: 0.4, pan: 0.45, delay: Double(i) * 0.02)) }
        } else if pos == 6, chance(0.35) {
            for (i, m) in chord.suffix(3).enumerated() { voices.append(Voice(kind: .keys, freq: Self.hz(m), vel: 0.45, pan: 0.5, delay: Double(i) * 0.012)) }
        } else if pos == 11, chance(0.15) {
            voices.append(Voice(kind: .keys, freq: Self.hz(chord.last!), vel: 0.4, pan: 0.6))
        }

        // Bass.
        let root = Self.roots[ci]
        if pos == 0 && firstBarOfChord || pos == 0 && chance(0.5) { voices.append(Voice(kind: .bass, freq: Self.hz(root), vel: 1, pan: 0.5)) }
        if pos == 7, chance(0.3) { voices.append(Voice(kind: .bass, freq: Self.hz(root), vel: 0.6, pan: 0.5)) }
        if pos == 10, chance(0.25) { voices.append(Voice(kind: .bass, freq: Self.hz(root + 7), vel: 0.55, pan: 0.5)) }

        // Watery bell plinks.
        if [2, 9, 14].contains(pos), chance(0.14) {
            let m = Self.melody[ci][Int(rng.next() % 4)]
            voices.append(Voice(kind: .bell, freq: Self.hz(m), vel: rng.range(0.6, 1), pan: Float(rng.range(0.15, 0.85))))
        }

        // Lazy beat.
        if drums {
            // Kick keeps its phase on retrigger, so there's no click.
            if pos == 0 || (pos == 10 && chance(0.3)) { kickAge = 0; kickVel = pos == 10 ? 0.55 : 1 }
            if pos == 8 && chance(0.6) { kickAge = 0; kickVel = 0.8 }
            if pos == 4 || pos == 12 { snareAge = 0; snareVel = 0.8 }
            if pos % 4 == 2 { hatAge = 0; hatVel = 0.6 }
            else if pos % 4 == 0, chance(0.5) { hatAge = 0; hatVel = 0.4 }
        }

        // Keep polyphony bounded.
        if voices.count > 60 { voices.removeFirst(voices.count - 60) }
    }

    /// One stereo sample, roughly -0.8…0.8.
    public mutating func next() -> (Float, Float) {
        if n >= nextStepAt { trigger() }
        n += 1
        let dt = 1 / sampleRate
        t += dt

        let wow = 1 + 0.0025 * sin(2 * .pi * 0.33 * t)          // tape wobble
        let tremolo = 1 + 0.12 * sin(2 * .pi * 4.2 * t)
        var dryL = 0.0, dryR = 0.0, sendL = 0.0, sendR = 0.0

        for i in voices.indices {
            voices[i].age += dt
            let v = voices[i]
            let a = v.age - v.delay
            guard a > 0 else { continue }
            var s = 0.0, send = 0.0
            switch v.kind {
            case .keys:
                voices[i].phase += v.freq * wow * dt
                voices[i].phase2 += v.freq * wow * dt
                let index = 1.1 * exp(-a / 0.22) + 0.22
                let env = min(1, a / 0.004) * exp(-a / 2.0)
                s = sin(2 * .pi * voices[i].phase + index * sin(2 * .pi * voices[i].phase2)) * env * tremolo * v.vel * 0.075
                send = s * 0.3
            case .bell:
                voices[i].phase += v.freq * wow * dt
                let env = min(1, a / 0.002) * exp(-a / 0.9)
                s = (sin(2 * .pi * voices[i].phase) + 0.3 * sin(2 * .pi * voices[i].phase * 2.76)) / 1.3 * env * v.vel * 0.05
                send = s * 0.9
            case .bass:
                voices[i].phase += v.freq * dt
                let env = min(1, a / 0.01) * exp(-a / 0.8)
                s = (sin(2 * .pi * voices[i].phase) + 0.2 * sin(4 * .pi * voices[i].phase)) * env * v.vel * 0.2
            case .pad:
                voices[i].phase += v.freq * wow * dt
                voices[i].phase2 += v.freq * 1.005 * wow * dt
                let env = min(1, a / 1.6) * exp(-a / 5)
                s = (sin(2 * .pi * voices[i].phase) + sin(2 * .pi * voices[i].phase2)) * env * 0.012
                send = s * 0.5
            }
            let p = Double(v.pan)
            dryL += s * (1 - p) * 2; dryR += s * p * 2
            sendL += send * (1 - p); sendR += send * p
        }
        if n % 1024 == 0 { voices.removeAll { v in
            switch v.kind {
            case .keys: v.age > 22
            case .bell: v.age > 10
            case .bass: v.age > 9
            case .pad: v.age > 40
            }
        } }

        // Drums.
        var drums = 0.0
        kickAge += dt
        if kickAge < 0.6 {
            let f = 46 + 80 * exp(-kickAge / 0.03)
            kickPhase += f * dt
            drums += sin(2 * .pi * kickPhase) * exp(-kickAge / 0.2) * kickVel * 0.24
        }
        let noise = rng.bipolar()
        snareAge += dt
        snLP1 += 0.4 * (noise - snLP1)
        snLP2 += 0.03 * (snLP1 - snLP2)
        if snareAge < 0.5 {
            drums += Double(snLP1 - snLP2) * exp(-snareAge / 0.09) * snareVel * 0.12
            drums += sin(2 * .pi * 185 * snareAge) * exp(-snareAge / 0.04) * snareVel * 0.04
        }
        hatAge += dt
        hatLP += 0.55 * (noise - hatLP)
        if hatAge < 0.2 { drums += Double(noise - hatLP) * exp(-hatAge / 0.02) * hatVel * 0.025 }
        // Sidechain: everything else dips a little under the kick.
        let duck = 1 - 0.12 * (kickAge < 0.4 ? exp(-kickAge / 0.12) : 0)

        // Ping-pong echo.
        let outL = delayL[dPos], outR = delayR[dPos]
        delayL[dPos] = Float(sendL) + outR * 0.42
        delayR[dPos] = Float(sendR) + outL * 0.42
        dPos = (dPos + 1) % dLen

        let fadeIn = min(1, t / 4)
        var l = Float(((dryL + Double(outL) * 0.8) * duck + drums) * fadeIn)
        var r = Float(((dryR + Double(outR) * 0.8) * duck + drums) * fadeIn)
        // Warm low-pass, then a gentle soft clip.
        lpL += 0.22 * (l - lpL); lpR += 0.22 * (r - lpR)
        l = tanh(lpL * 1.3) * 0.85
        r = tanh(lpR * 1.3) * 0.85
        return (l, r)
    }
}

/// Realistic bubble sounds. Each bubble rings at its natural (Minnaert) frequency, which depends on its size,
/// and the pitch sweeps up quickly as it rises to the surface, dying away within a few dozen milliseconds.
/// Model after van den Doel, "Physically based models for liquid sounds" (2005).
public enum Bubbles {
    /// One bubble of radius `mm` millimetres starting at `start` seconds.
    public static func add(to out: inout [Float], at start: Double, radiusMM mm: Double, volume: Double, rise: Double = 0.1,
                           sampleRate: Double = 44_100) {
        let r = mm / 1000
        let f0 = 3.0 / r                                  // ~3 kHz for a 1 mm bubble
        let d = 0.13 * f0 + 0.0072 * pow(f0, 1.5)          // damping, 1/s
        let sigma = rise * d                               // pitch rise rate
        let length = min(0.25, 6 / d)
        let s0 = Int(start * sampleRate)
        var phase = 0.0
        for i in 0..<Int(length * sampleRate) where s0 + i < out.count {
            let tt = Double(i) / sampleRate
            phase += f0 * (1 + sigma * tt) / sampleRate
            // Slightly softer attack than a pure impulse, so small bubbles don't tick.
            let env = min(1, tt * 1500) * exp(-d * tt)
            out[s0 + i] += Float(sin(2 * .pi * phase) * env * volume)
        }
    }

    /// A burst of bubbles, mostly small and bright with a few bigger, deeper "bloops".
    public static func burst(count: Int, over seconds: Double, seed: UInt64 = 7, volume: Double = 0.4,
                             sampleRate: Double = 44_100) -> [Float] {
        var rng = XorShift(seed: seed)
        var out = [Float](repeating: 0, count: Int((seconds + 0.3) * sampleRate))
        for i in 0..<count {
            let start = seconds * pow(Double(i) / Double(max(1, count - 1)), 1.2) + rng.range(-0.02, 0.02)
            let big = rng.range(0, 1) < 0.35
            let mm = big ? rng.range(4.5, 9) : rng.range(2, 4.5)
            add(to: &out, at: max(0, start), radiusMM: mm, volume: volume * (big ? 1 : rng.range(0.4, 0.8)),
                rise: big ? 0.18 : 0.1, sampleRate: sampleRate)
        }
        let peak = out.map { abs($0) }.max() ?? 1
        return peak > 0.9 ? out.map { $0 * 0.9 / peak } : out
    }

    /// A single round "bloop".
    public static func single(radiusMM mm: Double = 5, volume: Double = 0.5, sampleRate: Double = 44_100) -> [Float] {
        var out = [Float](repeating: 0, count: Int(0.3 * sampleRate))
        add(to: &out, at: 0, radiusMM: mm, volume: volume, rise: 0.18, sampleRate: sampleRate)
        return out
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
