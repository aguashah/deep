import AVFoundation
import DeepCore
import Foundation

/// One shared audio session. `.playback` so the music and sounds play even with the silent switch on
/// (each has its own toggle on the Me tab); `.mixWithOthers` so your own music keeps playing underneath.
@MainActor
private enum AudioSession {
    static var ready = false
    static func prepare() {
        guard !ready else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            ready = true
        } catch {
            print("Deep audio: session error \(error)")
        }
    }
}

/// Pre-rendered synth sounds, played with AVAudioPlayer.
@MainActor
private final class SoundBank<Key: Hashable> {
    private var players: [Key: AVAudioPlayer] = [:]
    private let make: (Key) -> [Float]
    init(samples make: @escaping (Key) -> [Float]) { self.make = make }
    convenience init(_ notes: @escaping (Key) -> [Synth.Note]) { self.init(samples: { Synth.render(notes($0)) }) }

    func play(_ k: Key, volume: Float = 1) {
        AudioSession.prepare()
        if players[k] == nil {
            players[k] = try? AVAudioPlayer(data: Synth.wav(make(k)))
            players[k]?.prepareToPlay()
        }
        guard let p = players[k] else { return }
        p.volume = volume
        p.currentTime = 0
        p.play()
    }
}

// MARK: - Session cues

/// Chimes during sessions so you can train with your eyes closed.
@MainActor
enum Cues {
    enum Sound: Hashable { case inhale, exhale, hold, breathe, tick, done }

    static var enabled: Bool { UserDefaults.standard.object(forKey: "soundCues") as? Bool ?? true }

    private static let bank = SoundBank<Sound> { s in
        switch s {
        case .inhale: [.init(523.25, at: 0, for: 0.5, volume: 0.22), .init(659.25, at: 0.12, for: 0.5, volume: 0.2)]
        case .exhale: [.init(659.25, at: 0, for: 0.5, volume: 0.2), .init(523.25, at: 0.12, for: 0.5, volume: 0.2)]
        case .hold: [.init(392.0, at: 0, for: 0.9, volume: 0.3), .init(587.33, at: 0.15, for: 0.9, volume: 0.25)]
        case .breathe: [.init(783.99, at: 0, for: 0.8, volume: 0.3), .init(1046.5, at: 0.14, for: 0.9, volume: 0.28)]
        case .tick: [.init(880, at: 0, for: 0.1, volume: 0.22, wave: .sine)]
        case .done: [.init(523.25, at: 0, for: 0.9), .init(659.25, at: 0.1, for: 0.9), .init(783.99, at: 0.2, for: 1.1)]
        }
    }

    static func prepare() { AudioSession.prepare() }
    static func play(_ s: Sound) { if enabled { bank.play(s) } }
}

// MARK: - UI sound effects

/// Game-style sounds for buttons, answers and celebrations.
@MainActor
enum SFX {
    enum Sound: Hashable { case tap, select, correct, wrong, complete, fail, rankUp, record, tab, bubbles, bubble }

    static var enabled: Bool { UserDefaults.standard.object(forKey: "sfx") as? Bool ?? true }

    private static let bank = SoundBank<Sound>(samples: { s in
        switch s {
        case .bubbles: return Bubbles.burst(count: 14, over: 1.1)
        case .bubble: return Bubbles.single(radiusMM: 5.5)
        default: return Synth.render(notes(s))
        }
    })

    private static func notes(_ s: Sound) -> [Synth.Note] {
        switch s {
        case .bubbles, .bubble: []
        case .tap: [.init(480, at: 0, for: 0.07, volume: 0.22, wave: .sine, glideTo: 760)]
        case .select: [.init(700, at: 0, for: 0.06, volume: 0.18, wave: .sine, glideTo: 900)]
        case .tab: [.init(1200, at: 0, for: 0.04, volume: 0.1, wave: .sine)]
        case .correct:
            [.init(1046.5, at: 0, for: 0.35, volume: 0.32), .init(1567.98, at: 0.09, for: 0.5, volume: 0.32)]
        case .wrong:
            [.init(233.08, at: 0, for: 0.16, volume: 0.32, wave: .soft), .init(185.0, at: 0.15, for: 0.28, volume: 0.32, wave: .soft)]
        case .complete:
            [.init(523.25, at: 0, for: 0.3), .init(659.25, at: 0.09, for: 0.3), .init(783.99, at: 0.18, for: 0.3),
             .init(1046.5, at: 0.27, for: 1.0, volume: 0.32), .init(1318.5, at: 0.27, for: 1.0, volume: 0.18),
             .init(1567.98, at: 0.27, for: 1.0, volume: 0.12)]
        case .fail:
            [.init(392.0, at: 0, for: 0.3, volume: 0.25), .init(329.63, at: 0.15, for: 0.3, volume: 0.25), .init(261.63, at: 0.3, for: 0.6, volume: 0.25)]
        case .record:
            [.init(783.99, at: 0, for: 0.25), .init(1046.5, at: 0.1, for: 0.25), .init(1318.5, at: 0.2, for: 0.25),
             .init(1567.98, at: 0.3, for: 1.1, volume: 0.3), .init(2093.0, at: 0.3, for: 1.1, volume: 0.12)]
        case .rankUp:
            [.init(523.25, at: 0, for: 0.25), .init(659.25, at: 0.1, for: 0.25), .init(783.99, at: 0.2, for: 0.25),
             .init(1046.5, at: 0.3, for: 0.25), .init(1318.5, at: 0.4, for: 0.25),
             .init(1046.5, at: 0.55, for: 1.6, volume: 0.28), .init(1318.5, at: 0.55, for: 1.6, volume: 0.22),
             .init(1567.98, at: 0.55, for: 1.6, volume: 0.2), .init(2093.0, at: 0.55, for: 1.6, volume: 0.1)]
        }
    }

    static func play(_ s: Sound) { if enabled { bank.play(s) } }
}

// MARK: - Background music

/// Soothing lo-fi music. Generated live (see `LofiMusic`), so it never repeats exactly and needs no licence.
/// If you add a licensed track (an .mp3 or .m4a) to the app bundle, it loops that instead.
///
/// It never just stops: it steps down as you go deeper.
/// Home screens: full. Lessons: quieter. Breathing sessions: quieter still and muffled, as if you'd gone underwater.
@MainActor
final class Music {
    static let shared = Music()

    static var enabled: Bool { UserDefaults.standard.object(forKey: "music") as? Bool ?? true }

    /// Lower = deeper = quieter and more muffled.
    enum Level: Int, Comparable {
        case session, lesson, home
        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
        var volume: Float { [0.22, 0.42, 0.7][rawValue] }
        /// Low-pass cutoff in Hz. Home is wide open.
        var cutoff: Float { [700, 3500, 18_000][rawValue] }
    }

    private let engine = AVAudioEngine()
    private let filter = AVAudioUnitEQ(numberOfBands: 1)
    private var source: AVAudioSourceNode?
    private var track: AVAudioPlayer?
    /// Screens currently on top, each asking for a level. The deepest one wins.
    private var requests: [UUID: Level] = [:]
    private var fade: Timer?

    private init() {
        let band = filter.bands[0]
        band.filterType = .lowPass
        band.frequency = Level.home.cutoff
        band.bypass = false
        // Route changes (headphones, Bluetooth) and interruptions stop the engine. Start it again if we should be playing.
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.restartIfNeeded() }
        }
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.restartIfNeeded() }
        }
    }

    private var level: Level { requests.values.min() ?? .home }

    private func restartIfNeeded() {
        guard Self.enabled, source != nil, !engine.isRunning else { return }
        start()
    }

    private func start() {
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
        } catch {
            print("Deep audio: engine start failed \(error)")
        }
    }

    /// Debug: is sound actually coming out?
    var isPlaying: Bool { track?.isPlaying ?? engine.isRunning }

    /// A screen wants the music at `level` while it's showing. Call `leave` with the token when it goes.
    @discardableResult
    func enter(_ level: Level) -> UUID {
        let id = UUID()
        requests[id] = level
        update()
        return id
    }

    func leave(_ id: UUID?) {
        guard let id else { return }
        requests[id] = nil
        update()
    }

    /// App came back to the foreground, or a setting changed.
    func update() {
        Self.enabled ? fadeIn() : fadeOut()
    }

    private func setUp() {
        guard source == nil, track == nil else { return }
        AudioSession.prepare()
        if let url = ["mp3", "m4a"].lazy.compactMap({ Bundle.main.url(forResource: nil, withExtension: $0) }).first,
           let p = try? AVAudioPlayer(contentsOf: url) {
            p.numberOfLoops = -1
            p.volume = 0
            track = p
            return
        }
        let gen = AmbienceBox()
        let format = AVAudioFormat(standardFormatWithSampleRate: gen.sampleRate, channels: 2)!
        let node = Self.makeSourceNode(gen, format: format)
        engine.attach(node)
        engine.attach(filter)
        engine.connect(node, to: filter, format: format)
        engine.connect(filter, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0
        source = node
    }

    /// Built outside the main actor: the render block runs on the real-time audio thread.
    nonisolated private static func makeSourceNode(_ gen: AmbienceBox, format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { _, _, frameCount, abl -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(abl)
            guard buffers.count >= 2,
                  let l = buffers[0].mData?.assumingMemoryBound(to: Float.self),
                  let r = buffers[1].mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            for i in 0..<Int(frameCount) {
                let s = gen.next()
                l[i] = s.0; r[i] = s.1
            }
            return noErr
        }
    }

    private var volume: Float {
        get { track?.volume ?? engine.mainMixerNode.outputVolume }
        set { if let track { track.volume = newValue } else { engine.mainMixerNode.outputVolume = newValue } }
    }

    private func fadeIn() {
        setUp()
        if let track { if !track.isPlaying { track.play() } } else if !engine.isRunning { start() }
        let l = level
        ramp(volume: l.volume, cutoff: l.cutoff, seconds: 1.5, then: nil)
        #if DEBUG
        print("Deep audio: level \(l), playing=\(isPlaying)")
        #endif
    }

    private func fadeOut() {
        guard source != nil || track != nil else { return }
        ramp(volume: 0, cutoff: filter.bands[0].frequency, seconds: 1.2) { [weak self] in
            guard let self else { return }
            if let t = self.track { t.pause() } else { self.engine.pause() }
        }
    }

    /// Glides volume and the low-pass together, so moving between screens feels like sinking or surfacing.
    private func ramp(volume target: Float, cutoff: Float, seconds: Double, then done: (() -> Void)?) {
        fade?.invalidate()
        let startVolume = volume
        let startCutoff = filter.bands[0].frequency
        let steps = 40
        var n = 0
        fade = Timer.scheduledTimer(withTimeInterval: seconds / Double(steps), repeats: true) { [weak self] t in
            MainActor.assumeIsolated {
                guard let self else { t.invalidate(); return }
                n += 1
                let k = Float(n) / Float(steps)
                let eased = k * k * (3 - 2 * k)
                self.volume = startVolume + (target - startVolume) * eased
                // Cutoff moves on a log scale so the sweep sounds even.
                self.filter.bands[0].frequency = startCutoff * pow(cutoff / startCutoff, eased)
                if n >= steps { t.invalidate(); done?() }
            }
        }
    }
}

/// Holds the generator for the audio thread. Only the render callback touches it after setup.
private final class AmbienceBox: @unchecked Sendable {
    private var gen = LofiMusic()
    var sampleRate: Double { gen.sampleRate }
    func next() -> (Float, Float) { gen.next() }
}
