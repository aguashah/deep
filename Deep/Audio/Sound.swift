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
    private let make: (Key) -> [Synth.Note]
    init(_ make: @escaping (Key) -> [Synth.Note]) { self.make = make }

    func play(_ k: Key, volume: Float = 1) {
        AudioSession.prepare()
        if players[k] == nil {
            players[k] = try? AVAudioPlayer(data: Synth.wav(Synth.render(make(k))))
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

    private static let bank = SoundBank<Sound> { s in
        switch s {
        case .tap: [.init(480, at: 0, for: 0.07, volume: 0.22, wave: .sine, glideTo: 760)]
        case .select: [.init(700, at: 0, for: 0.06, volume: 0.18, wave: .sine, glideTo: 900)]
        case .tab: [.init(1200, at: 0, for: 0.04, volume: 0.1, wave: .sine)]
        case .bubble: [.init(420, at: 0, for: 0.16, volume: 0.35, wave: .bubble, glideTo: 1100)]
        case .bubbles:
            // A little cluster of bloops for the launch screen.
            [(0.00, 380.0), (0.14, 520), (0.22, 300), (0.38, 640), (0.47, 450), (0.66, 760), (0.80, 560), (1.02, 880)]
                .map { .init($0.1, at: $0.0, for: 0.18, volume: 0.3, wave: .bubble, glideTo: $0.1 * 2.4) }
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

/// Calm ocean soundscape on the home screens. Generated live (see `OceanAmbience`), so it never repeats and needs no licence.
/// If you add a licensed track (an .mp3 or .m4a) to the app bundle, it loops that instead.
/// It pauses during lessons and sessions, and comes back when you return.
@MainActor
final class Music {
    static let shared = Music()

    static var enabled: Bool { UserDefaults.standard.object(forKey: "music") as? Bool ?? true }

    private let engine = AVAudioEngine()
    private var source: AVAudioSourceNode?
    private var track: AVAudioPlayer?
    private var holds = 0
    private var fade: Timer?
    private let targetVolume: Float = 0.55

    private init() {
        // Route changes (headphones, Bluetooth) and interruptions stop the engine. Start it again if we should be playing.
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.restartIfNeeded() }
        }
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.restartIfNeeded() }
        }
    }

    private var shouldPlay: Bool { Self.enabled && holds == 0 }

    private func restartIfNeeded() {
        guard shouldPlay, source != nil, !engine.isRunning else { return }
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

    /// A full-screen lesson or session is on screen: fade the music out.
    func suspend() { holds += 1; update() }
    func resume() { holds = max(0, holds - 1); update() }
    /// App came back to the foreground, or a setting changed.
    func update() {
        shouldPlay ? fadeIn() : fadeOut()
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
        engine.connect(node, to: engine.mainMixerNode, format: format)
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
        ramp(to: targetVolume, then: nil)
        #if DEBUG
        print("Deep audio: music fade in, playing=\(isPlaying)")
        #endif
    }

    private func fadeOut() {
        guard source != nil || track != nil else { return }
        ramp(to: 0) { [weak self] in
            guard let self else { return }
            if let t = self.track { t.pause() } else { self.engine.pause() }
        }
    }

    private func ramp(to target: Float, then done: (() -> Void)?) {
        fade?.invalidate()
        let start = volume
        let steps = 30
        var n = 0
        fade = Timer.scheduledTimer(withTimeInterval: 1.2 / Double(steps), repeats: true) { [weak self] t in
            MainActor.assumeIsolated {
                guard let self else { t.invalidate(); return }
                n += 1
                self.volume = start + (target - start) * Float(n) / Float(steps)
                if n >= steps { t.invalidate(); done?() }
            }
        }
    }
}

/// Holds the generator for the audio thread. Only the render callback touches it after setup.
private final class AmbienceBox: @unchecked Sendable {
    private var gen = OceanAmbience()
    var sampleRate: Double { gen.sampleRate }
    func next() -> (Float, Float) { gen.next() }
}
